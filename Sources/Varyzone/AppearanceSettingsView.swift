import SwiftUI

struct AppearanceSettingsView: View {
    @Binding var transparency: Double
    @Binding var blurLevel: Double
    @Binding var tintRed: Double
    @Binding var tintGreen: Double
    @Binding var tintBlue: Double
    let onReset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Ablak megjelenése")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Háttér áttetszősége")
                    Spacer()
                    Text("\(Int(transparency * 100))%")
                        .foregroundStyle(.secondary)
                }
                Slider(value: $transparency, in: 0...1)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Háttér elmosása")
                    Spacer()
                    Text(blurLevelName)
                        .foregroundStyle(.secondary)
                }
                Slider(value: $blurLevel, in: 0...4, step: 1)
                    .help("Az ablak mögött látható tartalom elmosódását állítja.")
            }

            HStack {
                Text("Árnyalat")
                Spacer()
                Circle()
                    .fill(tintColor)
                    .frame(width: 24, height: 24)
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6),
                spacing: 8
            ) {
                ForEach(TintPalette.colors) { preset in
                    Button {
                        tintRed = preset.red
                        tintGreen = preset.green
                        tintBlue = preset.blue
                    } label: {
                        Circle()
                            .fill(preset.color)
                            .frame(width: 24, height: 24)
                            .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .help(preset.name)
                }
            }

            colorComponentSlider("Piros", value: $tintRed, tint: .red)
            colorComponentSlider("Zöld", value: $tintGreen, tint: .green)
            colorComponentSlider("Kék", value: $tintBlue, tint: .blue)

            Button("Terminál alapértékei", action: onReset)
        }
    }

    private func colorComponentSlider(
        _ name: String,
        value: Binding<Double>,
        tint: Color
    ) -> some View {
        HStack(spacing: 8) {
            Text(name)
                .frame(width: 44, alignment: .leading)
            Slider(value: value, in: 0...1)
                .tint(tint)
            Text("\(Int(value.wrappedValue * 255))")
                .monospacedDigit()
                .frame(width: 32, alignment: .trailing)
        }
    }

    private var tintColor: Color {
        Color(
            .sRGB,
            red: tintRed,
            green: tintGreen,
            blue: tintBlue,
            opacity: 1
        )
    }

    private var blurLevelName: String {
        switch Int(blurLevel) {
        case 0: "Minimális"
        case 1: "Enyhe"
        case 2: "Közepes"
        case 3: "Erős"
        default: "Maximális"
        }
    }
}

struct TintPreset: Identifiable {
    let name: String
    let red: Double
    let green: Double
    let blue: Double

    var id: String { name }
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }
}

enum TerminalBackgroundDefaults {
    static let transparency = 0.18
    static let blurLevel = 3.0
    static let tintRed = 0.10
    static let tintGreen = 0.11
    static let tintBlue = 0.13
    static let tintOpacity = 0.62
}

private enum TintPalette {
    static let colors = [
        TintPreset(name: "Grafit", red: 0.10, green: 0.11, blue: 0.13),
        TintPreset(name: "Palakék", red: 0.18, green: 0.27, blue: 0.40),
        TintPreset(name: "Tengerzöld", red: 0.12, green: 0.32, blue: 0.30),
        TintPreset(name: "Erdőzöld", red: 0.14, green: 0.30, blue: 0.20),
        TintPreset(name: "Bordó", red: 0.38, green: 0.14, blue: 0.19),
        TintPreset(name: "Lila", red: 0.30, green: 0.19, blue: 0.42),
        TintPreset(name: "Mályva", red: 0.48, green: 0.24, blue: 0.38),
        TintPreset(name: "Rozsda", red: 0.52, green: 0.25, blue: 0.14),
        TintPreset(name: "Borostyán", red: 0.56, green: 0.38, blue: 0.13),
        TintPreset(name: "Homok", red: 0.55, green: 0.48, blue: 0.34),
        TintPreset(name: "Palaszürke", red: 0.36, green: 0.39, blue: 0.42),
        TintPreset(name: "Törtfehér", red: 0.88, green: 0.87, blue: 0.82),
    ]
}
