import SwiftUI

/// Mirrors the SVG compass dial in `web/index.html` / `app.js`: a
/// ring fixed to the photographer's current heading ("up"), with a
/// marker showing the sun's direction relative to that heading.
struct CompassDialView: View {
    let sunAzimuth: Double
    let heading: Double

    private var relativeSunAngle: Double {
        PlacementAdvisor.normalize(sunAzimuth - heading)
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.4), lineWidth: 2)

                ForEach(Array(zip(["N", "E", "S", "W"], [0, 90, 180, 270])), id: \.0) { label, angle in
                    Text(label)
                        .font(.caption2)
                        .foregroundColor(.gray)
                        .position(pointOnCircle(center: CGPoint(x: size / 2, y: size / 2), radius: size / 2 - 10, angleDeg: Double(angle)))
                }

                // Sun marker: line + dot rotated to the sun's relative angle.
                SunMarkerShape()
                    .stroke(Color.orange, lineWidth: 3)
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(relativeSunAngle))

                Circle()
                    .fill(Color.gray)
                    .frame(width: 6, height: 6)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func pointOnCircle(center: CGPoint, radius: CGFloat, angleDeg: Double) -> CGPoint {
        // 0deg = up (north), clockwise — matches compass convention.
        let rad = (angleDeg - 90) * .pi / 180
        return CGPoint(x: center.x + radius * cos(rad), y: center.y + radius * sin(rad))
    }
}

/// A simple line-from-center-to-top shape, used as the rotating sun
/// indicator on the compass dial.
private struct SunMarkerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let top = CGPoint(x: rect.midX, y: rect.minY + 10)
        path.move(to: center)
        path.addLine(to: top)
        path.addEllipse(in: CGRect(x: top.x - 6, y: top.y - 6, width: 12, height: 12))
        return path
    }
}

#Preview {
    CompassDialView(sunAzimuth: 270, heading: 0)
        .frame(width: 220, height: 220)
        .padding()
}
