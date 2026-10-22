import SwiftUI

// MARK: - RadialWheelView

/// The main radial wheel UI, rendered with SwiftUI's `Canvas` / `Path`.
///
/// **Design (from backlog Section 2):**
/// - Built on Liquid Glass material (`.glassEffect()` on macOS 26+)
/// - Only the hovered segment goes solid red; all others stay neutral glass
/// - Center hub shows file thumbnail + filename + size
/// - Watermelon-themed: red accent, optional black seed-shaped icon marks
struct RadialWheelView: View {
    let wheelType: WheelType
    let onSegmentSelected: (WheelSegment) -> Void
    let onDismiss: () -> Void

    @State private var hoveredSegment: WheelSegment?
    @State private var isAppearing = false

    // Geometry
    private let innerRadius: CGFloat = 50
    private let outerRadius: CGFloat = 150
    private let centerSize: CGFloat = 80

    var body: some View {
        ZStack {
            // Semi-transparent backdrop for dismissal
            Color.black.opacity(0.001)
                .onTapGesture {
                    onDismiss()
                }

            // Radial wheel
            ZStack {
                // Segments
                ForEach(Array(wheelType.segments.enumerated()), id: \.element.id) { index, segment in
                    SegmentView(
                        segment: segment,
                        index: index,
                        totalSegments: wheelType.segments.count,
                        innerRadius: innerRadius,
                        outerRadius: outerRadius,
                        isHovered: hoveredSegment == segment
                    )
                    .onHover { hovering in
                        withAnimation(.easeInOut(duration: 0.15)) {
                            hoveredSegment = hovering ? segment : nil
                        }
                        if hovering {
                            onSegmentSelected(segment)
                            // Haptic feedback on segment transition (M10)
                            NSHapticFeedbackManager.defaultPerformer.perform(
                                .levelChange,
                                performanceTime: .now
                            )
                        }
                    }
                    .onTapGesture {
                        onSegmentSelected(segment)
                    }
                }

                // Center hub
                CenterHubView(wheelType: wheelType)
            }
            .scaleEffect(isAppearing ? 1.0 : 0.5)
            .opacity(isAppearing ? 1.0 : 0.0)
        }
        .frame(width: 400, height: 400)
        .onAppear {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                isAppearing = true
            }
        }
    }
}

// MARK: - SegmentView

/// A single petal/segment of the radial wheel.
struct SegmentView: View {
    let segment: WheelSegment
    let index: Int
    let totalSegments: Int
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    let isHovered: Bool

    private var startAngle: Angle {
        Angle(degrees: Double(index) / Double(totalSegments) * 360.0 - 90.0)
    }

    private var endAngle: Angle {
        Angle(degrees: Double(index + 1) / Double(totalSegments) * 360.0 - 90.0)
    }

    private var midAngle: Angle {
        Angle(degrees: (startAngle.degrees + endAngle.degrees) / 2.0)
    }

    var body: some View {
        ZStack {
            // Segment shape
            SegmentShape(
                innerRadius: innerRadius,
                outerRadius: isHovered ? outerRadius + 8 : outerRadius,
                startAngle: startAngle,
                endAngle: endAngle
            )
            .fill(isHovered
                ? AnyShapeStyle(Color.red.opacity(0.85))
                : AnyShapeStyle(.ultraThinMaterial)
            )
            .overlay {
                SegmentShape(
                    innerRadius: innerRadius,
                    outerRadius: isHovered ? outerRadius + 8 : outerRadius,
                    startAngle: startAngle,
                    endAngle: endAngle
                )
                .strokeBorder(
                    isHovered ? Color.red : Color.white.opacity(0.2),
                    lineWidth: 1
                )
            }
            .shadow(color: isHovered ? .red.opacity(0.4) : .clear, radius: 12)

            // Icon + label positioned at the midpoint of the segment
            let iconRadius = (innerRadius + outerRadius) / 2
            let iconX = iconRadius * CGFloat(cos(midAngle.radians))
            let iconY = iconRadius * CGFloat(sin(midAngle.radians))

            VStack(spacing: 4) {
                Image(systemName: segment.iconName)
                    .font(.system(size: isHovered ? 22 : 18, weight: .medium))
                    .foregroundStyle(isHovered ? .white : .primary)
                Text(segment.label)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(isHovered ? .white : .secondary)
            }
            .offset(x: iconX, y: iconY)
        }
        .animation(.easeInOut(duration: 0.15), value: isHovered)
    }
}

// MARK: - SegmentShape

/// A fan/petal shape for a single radial segment.
struct SegmentShape: InsettableShape {
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    let startAngle: Angle
    let endAngle: Angle
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let innerR = innerRadius - insetAmount
        let outerR = outerRadius - insetAmount

        var path = Path()

        // Outer arc
        path.addArc(center: center, radius: outerR,
                     startAngle: startAngle, endAngle: endAngle,
                     clockwise: false)

        // Line to inner arc
        path.addArc(center: center, radius: innerR,
                     startAngle: endAngle, endAngle: startAngle,
                     clockwise: true)

        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> SegmentShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}

// MARK: - CenterHubView

/// The center hub of the wheel showing the wheel type and file info.
struct CenterHubView: View {
    let wheelType: WheelType

    var body: some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 80, height: 80)
                .overlay {
                    Circle()
                        .strokeBorder(Color.red.opacity(0.3), lineWidth: 1.5)
                }
                .shadow(color: .black.opacity(0.2), radius: 8)

            VStack(spacing: 2) {
                Image(systemName: "circle.hexagongrid.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.red.gradient)
                Text(wheelType.rawValue)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(wheelType.modifierKeyLabel)
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

// MARK: - Preview

#Preview("Converter Wheel") {
    RadialWheelView(
        wheelType: .converter,
        onSegmentSelected: { _ in },
        onDismiss: {}
    )
    .frame(width: 400, height: 400)
    .background(.black.opacity(0.3))
}

#Preview("Tools Wheel") {
    RadialWheelView(
        wheelType: .tools,
        onSegmentSelected: { _ in },
        onDismiss: {}
    )
    .frame(width: 400, height: 400)
    .background(.black.opacity(0.3))
}
