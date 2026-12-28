"""Capture both launch variants on the already provisioned iPhone simulator."""
import signal
import subprocess
import sys
import time
from pathlib import Path


def stop(recorder):
    if recorder.poll() is not None:
        raise RuntimeError("Recorder stopped before launch finished")
    recorder.send_signal(signal.SIGINT)
    try:
        # Finalizing H.264 and writing moov exceeded 12 s on the hosted Intel runner.
        status = recorder.wait(timeout=60)
    except subprocess.TimeoutExpired:
        recorder.kill()
        recorder.wait(timeout=5)
        raise
    if status not in (0, 130, -signal.SIGINT):
        raise RuntimeError(f"Simulator recorder failed ({status})")


def record(device, evidence):
    simctl = subprocess.check_output(["xcrun", "--find", "simctl"], text=True).strip()
    subprocess.run([simctl, "bootstatus", device, "-b"], check=True, timeout=90)
    for name, reduce in (("cold-motion-enabled", "NO"), ("cold-reduce-motion", "YES")):
        movie = evidence / f"{name}.mp4"
        with (evidence / f"{name}.log").open("w") as log:
            # Signal simctl itself. Launch atomically terminates any previous instance.
            with subprocess.Popen([simctl, "io", device, "recordVideo", "--codec=h264", "--force", str(movie)],
                                  stdout=log, stderr=subprocess.STDOUT) as recorder:
                try:
                    time.sleep(2)
                    if recorder.poll() is not None:
                        raise RuntimeError(f"Recorder exited early: {name}")
                    launched = subprocess.check_output(
                        [simctl, "launch", "--terminate-running-process", device, "com.vekaid.app",
                         "-vekaid.native.reduceMotion.v1", reduce], text=True, timeout=45)
                    with (evidence / "motion-launch.txt").open("a") as launch_log:
                        launch_log.write(launched)
                    time.sleep(5)
                finally:
                    stop(recorder)
        data = movie.read_bytes()
        if b"moov" not in data or b"mdat" not in data:
            raise RuntimeError(f"Incomplete recording: {name}")


if __name__ == "__main__":
    record(sys.argv[1], Path("simulator-evidence"))
