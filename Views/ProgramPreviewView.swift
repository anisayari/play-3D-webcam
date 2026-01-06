import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ProgramPreviewView: View {
    let program: WorkoutProgram
    @State private var renderedImage: UIImage?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ProgramPreviewCard(program: program)
                    .padding(16)
                    .background(Theme.bg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.line, lineWidth: 1)
                    )
                    .padding(.top, 12)

                if let image = renderedImage {
                    ShareLink(item: ShareableImage(image: image), preview: SharePreview(program.name, image: Image(uiImage: image))) {
                        Text("Share image")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.fg)
                } else {
                    Text("Rendering image...")
                        .foregroundStyle(Theme.muted)
                }

                Button("Refresh image") {
                    render()
                }
                .buttonStyle(.bordered)
                .tint(Theme.fg)
            }
            .padding()
        }
        .background(Theme.bg)
        .navigationTitle("Preview")
        .onAppear {
            render()
        }
    }

    private func render() {
        let view = ProgramPreviewCard(program: program)
            .padding(24)
            .background(Theme.bg)
            .frame(width: 600)

        let renderer = ImageRenderer(content: view)
        renderer.scale = UIScreen.main.scale
        renderedImage = renderer.uiImage
    }
}

private struct ShareableImage: Transferable {
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { shareable in
            guard let data = shareable.image.pngData() else {
                throw ShareError.renderFailed
            }
            return data
        }
    }

    enum ShareError: Error {
        case renderFailed
    }
}

#Preview {
    NavigationStack {
        ProgramPreviewView(program: WorkoutProgram.sample())
    }
}
