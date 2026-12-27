"""Local-only QR matrix for the Windows companion. No network or file output."""
import sys
import qrcode

# Windows PowerShell may prefix piped UTF-8 input with a BOM.
value = sys.stdin.buffer.read(2048).decode("utf-8-sig").strip()
if not value.startswith("https://vekaid-t-engine.github.io/vekaid-app/#pair="):
    raise SystemExit("Invalid invitation")
qr = qrcode.QRCode(border=4, error_correction=qrcode.constants.ERROR_CORRECT_M)
qr.add_data(value)
qr.make(fit=True)
for row in qr.get_matrix():
    print("".join("1" if cell else "0" for cell in row))
