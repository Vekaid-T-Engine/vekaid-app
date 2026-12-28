import Foundation

/// Vek, a silver night owl. Local coordinates in a 200-point square. Each plate is a
/// closed sequence of quadratic curves, shared with the offline motion proof.
struct NativeVekArt {
    enum Finish: String { case silver, edge, graphite, enamel, ice, pupil, light, shadow }
    struct Plate {
        let finish: Finish
        let start: CGPoint
        let curves: [(control: CGPoint, end: CGPoint)]
    }
    private(set) var plates: [Plate] = []

    init(_ p: NativeVekMotion) {
        typealias Point = (Double, Double)
        func plate(_ finish: Finish, _ origin: Point, angle: Double = 0, mirror: Double = 1,
                   _ start: Point, _ curves: [(Point, Point)]) {
            let a = angle * .pi / 180
            let c = cos(a), s = sin(a)
            func point(_ q: Point) -> CGPoint {
                CGPoint(x: origin.0 + mirror * (q.0*c - q.1*s), y: origin.1 + q.0*s + q.1*c)
            }
            plates.append(Plate(finish: finish, start: point(start), curves: curves.map { (point($0.0), point($0.1)) }))
        }
        func oval(_ finish: Finish, _ at: Point, _ w: Double, _ h: Double, angle: Double = 0) {
            let k = 0.414214
            let d = 0.707107
            plate(finish, at, angle: angle, (0,-h), [
                ((w*k,-h),(w*d,-h*d)), ((w,-h*k),(w,0)), ((w,h*k),(w*d,h*d)), ((w*k,h),(0,h)),
                ((-w*k,h),(-w*d,h*d)), ((-w,h*k),(-w,0)), ((-w,-h*k),(-w*d,-h*d)), ((-w*k,-h),(0,-h))])
        }
        let x = 100 + p.lean
        let y = 122 + p.lift
        oval(.shadow, (100,181), 39 + p.lift*0.6, 5)
        for side in [-1.0, 1.0] {
            let pivot = (x + side*29, y-4)
            let angle = -p.wing - max(0, side*p.salute)
            plate(.edge, pivot, angle: angle, mirror: side, (-7,2), [
                ((17,-15),(25,16)), ((30,36),(16,51)), ((-8,43),(-7,2))])
            plate(.graphite, pivot, angle: angle, mirror: side, (2,2), [
                ((25,4),(22,26)), ((22,35),(16,46)), ((5,34),(2,2))])
            plate(.silver, pivot, angle: angle, mirror: side, (0,0), [
                ((25,-3),(24,30)), ((15,15),(0,14))])
        }
        oval(.graphite, (x,y+13), 42, 44)
        plate(.silver, (x,y), (0,56), [((-30,50),(-33,4)),((0,21),(33,4)),((30,50),(0,56))])
        for side in [-1.0,1.0] {
            plate(.enamel, (x,y), mirror: side, (0,36), [((8,24),(26,16)),((15,35),(0,44))])
            plate(.light, (x,y), mirror: side, (0,36), [((8,24),(26,16)),((17,23),(0,39))])
        }
        let head = (x + p.look*0.55, y-32+p.nod)
        let a = p.tilt * .pi / 180
        func face(_ dx: Double, _ dy: Double) -> Point {
            (head.0 + cos(a)*dx - sin(a)*dy, head.1 + sin(a)*dx + cos(a)*dy)
        }
        // Two swept ears join in a shallow V. Separate cheeks keep the eyes legible at 44 pt.
        plate(.edge, head, angle: p.tilt, (0,-42), [
            ((25,-42),(53,-56)), ((56,-34),(51,-22)), ((72,31),(0,48)),
            ((-72,31),(-51,-22)), ((-56,-34),(-53,-56)), ((-25,-42),(0,-42))])
        plate(.silver, head, angle: p.tilt, (0,-40), [
            ((27,-40),(51,-52)), ((47,-28),(49,-21)), ((69,29),(0,46)),
            ((-69,29),(-49,-21)), ((-47,-28),(-51,-52)), ((-27,-40),(0,-40))])
        for side in [-1.0,1.0] {
            func mask(_ finish: Finish, _ start: Point, _ curves: [(Point, Point)]) {
                plate(finish, head, angle: side*p.tilt, mirror: side, start, curves)
            }
            mask(.graphite, (0,-9), [((17,-30),(46,-43)),((41,-32),(45,-19)),
                ((64,22),(0,41)),((-6,15),(0,-9))])
            mask(.enamel, (0,-5), [((21,-25),(39,-25)),((63,15),(0,35)),((-5,16),(0,-5))])
            mask(.edge, (0,-14), [((20,-33),(43,-38)),((19,-29),(0,-5))])
            let dx = side*23 + p.look
            let eye = face(dx,4)
            let openness = p.eyeScale * (1-p.smile)
            if openness > 0.12 {
                oval(.ice, eye, 14, 17*openness, angle: p.tilt)
                oval(.pupil, face(dx+p.look*0.4,4+openness), 10, 13*openness, angle: p.tilt)
                oval(.light, face(dx-3,4-6*openness), 4.1, 4.1*openness, angle: p.tilt)
                oval(.edge, face(dx+4,4+6*openness), 1.8, 1.8*openness, angle: p.tilt)
            } else {
                let peak = -2 - 14*p.smile
                plate(.light, eye, angle: p.tilt, (-13,4), [((0,peak),(13,4)), ((0,peak-12),(-13,4))])
            }
        }
        plate(.silver, face(0,17), angle: p.tilt, (-8,-1), [((0,-7),(8,-1)),((6,6),(0,11)),((-6,6),(-8,-1))])
        if p.glint > 0 {
            for side in [-1.0,1.0] {
                let r = (side > 0 ? 10 : 6) * p.glint
                plate(.light, (100+side*76, 80-32*p.glint+side*8), (0,-r), [
                    ((1,-1),(r,0)), ((1,1),(0,r)), ((-1,1),(-r,0)), ((-1,-1),(0,-r))])
            }
        }
    }
}
