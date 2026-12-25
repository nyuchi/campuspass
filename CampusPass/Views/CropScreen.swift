import SwiftUI

/// Cuts a picture to the edges of the card. The card is found when it can be;
/// the holder drags any corner that is off.
struct CropScreen: View {
    let side: CardSide
    /// A photo the pass already wears, which starts from its own edges.
    let isCut: Bool
    let onUse: (Data) -> Void
    @State private var image: UIImage
    @State private var corners = CardPhoto.Corners.inset
    @Environment(\.dismiss) private var dismiss

    private static let cornerNames = ["Top left", "Top right", "Bottom right", "Bottom left"]

    init(image: UIImage, side: CardSide, isCut: Bool = false, onUse: @escaping (Data) -> Void) {
        self.side = side
        self.isCut = isCut
        self.onUse = onUse
        _image = State(initialValue: image)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Floor.itemGap) {
                Text("Drag the corners to the edges of your card.")
                    .foregroundStyle(Brand.neutralText)
                    .multilineTextAlignment(.center)
                GeometryReader { space in
                    picture(in: fitted(in: space.size))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Button("Use photo") {
                    guard let photo = CardPhoto.cut(image, to: corners) else { return }
                    onUse(photo)
                    dismiss()
                }
                .buttonStyle(PillButtonStyle())
                Button("Rotate") {
                    image = CardPhoto.upright(image, quarterTurns: 1)
                    findCard()
                }
                .buttonStyle(PillButtonStyle(prominent: false))
            }
            .font(.mzBody)
            .padding(Floor.page)
            .background(Brand.page)
            .navigationTitle("\(side.title) of your card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .interactiveDismissDisabled()
        .onAppear(perform: findCard)
    }

    private func findCard() {
        corners = isCut ? .full : CardPhoto.findCard(in: image) ?? .inset
    }

    private func fitted(in space: CGSize) -> CGSize {
        // Room for half a handle outside every edge.
        let room = CGSize(width: max(space.width - Floor.hitRegion, 1), height: max(space.height - Floor.hitRegion, 1))
        let scale = min(room.width / image.size.width, room.height / image.size.height)
        return CGSize(width: image.size.width * scale, height: image.size.height * scale)
    }

    private func picture(in size: CGSize) -> some View {
        let points = corners.points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
        let outline = Path { $0.addLines(points); $0.closeSubpath() }
        return ZStack {
            Image(uiImage: image)
                .resizable()
                .accessibilityLabel("The picture you chose")
            // Everything outside the card, dimmed.
            Path { $0.addRect(CGRect(origin: .zero, size: size)); $0.addPath(outline) }
                .fill(.black.opacity(0.55), style: FillStyle(eoFill: true))
            outline.stroke(.white, lineWidth: 2)
            ForEach(points.indices, id: \.self) { index in
                Circle()
                    .fill(.white)
                    .overlay { Circle().strokeBorder(.black, lineWidth: 2) }
                    .frame(width: 24, height: 24)
                    .frame(width: Floor.hitRegion, height: Floor.hitRegion)
                    .contentShape(Circle())
                    .position(points[index])
                    .gesture(DragGesture(coordinateSpace: .named("picture")).onChanged { drag in
                        corners.points[index] = CGPoint(x: min(max(drag.location.x / size.width, 0), 1),
                                                        y: min(max(drag.location.y / size.height, 0), 1))
                    })
                    .accessibilityLabel("\(Self.cornerNames[index]) corner")
            }
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(name: "picture")
    }
}
