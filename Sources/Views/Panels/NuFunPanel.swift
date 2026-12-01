import SwiftUI

/// "Thú cưng & Huy hiệu" panel: shows the coding pet Nu (drawn entirely
/// with SwiftUI shapes), its level / XP progress, activity counters and
/// the achievement badge grid. All data comes from `NuFunStore.shared`.
public struct NuFunPanel: View {
    @ObservedObject var preferences: EditorPreferences
    @ObservedObject private var store = NuFunStore.shared
    @Environment(\.dismiss) private var dismiss

    public init(preferences: EditorPreferences) {
        self.preferences = preferences
    }

    public var body: some View {
        let palette = preferences.activePalette
        CompatibleNavigationContainer {
            ScrollView {
                VStack(spacing: 18) {
                    petCard(palette: palette)
                    statsRow(palette: palette)
                    achievementsGrid(palette: palette)
                }
                .padding(16)
            }
            .background(Color(hex: palette.editorBackground).ignoresSafeArea())
            .navigationTitle(preferences.tr("Thú cưng & Huy hiệu", "Pet & Badges"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(preferences.tr("Đóng", "Done")) { dismiss() }
                }
            }
        }
    }

    // MARK: - Pet card

    private func petCard(palette: IDEColorPalette) -> some View {
        VStack(spacing: 10) {
            NuPetView(mood: store.petMood)
                .frame(height: 170)
                .padding(.top, 6)

            Text("Nu")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(Color(hex: palette.foreground))

            Text(preferences.tr("Cấp \(store.petLevel)", "Level \(store.petLevel)"))
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color(hex: palette.accent))

            // XP progress bar towards the next level.
            GeometryReader { barGeo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(hex: palette.foreground).opacity(0.14))
                    Capsule()
                        .fill(Color(hex: palette.accent))
                        .frame(width: max(6, barGeo.size.width * store.levelProgress))
                }
            }
            .frame(height: 10)
            .padding(.horizontal, 26)

            Text(preferences.tr(
                "\(store.xpIntoCurrentLevel)/200 XP — còn \(200 - store.xpIntoCurrentLevel) XP nữa lên cấp \(store.petLevel + 1)",
                "\(store.xpIntoCurrentLevel)/200 XP — \(200 - store.xpIntoCurrentLevel) XP to level \(store.petLevel + 1)"
            ))
            .font(.system(size: 12))
            .foregroundColor(Color(hex: palette.foreground).opacity(0.65))

            Text(moodText)
                .font(.system(size: 13))
                .foregroundColor(Color(hex: palette.foreground).opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(hex: palette.headerBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var moodText: String {
        switch store.petMood {
        case .happy:
            return preferences.tr("Đang vui vẻ — hôm nay code ngon lành!", "Happy — great coding today!")
        case .normal:
            return preferences.tr("Khá ổn — code tiếp chút nữa cho vui nhé.", "Doing fine — a bit more coding would be fun.")
        case .sleepy:
            return preferences.tr("Buồn ngủ rồi... lâu chưa thấy bạn code.", "Sleepy... it has been a while since you last coded.")
        }
    }

    // MARK: - Stats

    private func statsRow(palette: IDEColorPalette) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                statBox(palette: palette, icon: "square.and.arrow.down", value: store.saveCount, label: preferences.tr("Lần lưu", "Saves"))
                statBox(palette: palette, icon: "play.circle", value: store.runCount, label: preferences.tr("Lần chạy", "Runs"))
                statBox(palette: palette, icon: "arrow.up.circle", value: store.pushCount, label: preferences.tr("Lần push", "Pushes"))
                statBox(palette: palette, icon: "server.rack", value: store.deployCount, label: preferences.tr("Lần deploy", "Deploys"))
            }
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundColor(Color(hex: palette.accent))
                Text(preferences.tr(
                    "Chuỗi ngày code liên tiếp: \(store.currentStreak) ngày",
                    "Coding streak: \(store.currentStreak) day(s)"
                ))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color(hex: palette.foreground).opacity(0.85))
            }
        }
    }

    private func statBox(palette: IDEColorPalette, icon: String, value: Int, label: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(hex: palette.accent))
            Text("\(value)")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Color(hex: palette.foreground))
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(Color(hex: palette.foreground).opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(hex: palette.headerBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Achievements

    private func achievementsGrid(palette: IDEColorPalette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(preferences.tr("Huy hiệu", "Badges"))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color(hex: palette.foreground))

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                spacing: 10
            ) {
                ForEach(NuFunStore.allAchievements) { achievement in
                    achievementCell(palette: palette, achievement: achievement)
                }
            }
        }
    }

    private func achievementCell(palette: IDEColorPalette, achievement: NuAchievement) -> some View {
        let unlocked = store.isUnlocked(achievement)
        return VStack(spacing: 7) {
            ZStack {
                Circle()
                    .fill(unlocked
                        ? Color(hex: palette.accent).opacity(0.22)
                        : Color(hex: palette.foreground).opacity(0.08))
                    .frame(width: 46, height: 46)
                Image(systemName: unlocked ? achievement.icon : "lock.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(unlocked
                        ? Color(hex: palette.accent)
                        : Color(hex: palette.foreground).opacity(0.35))
            }
            Text(achievement.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color(hex: palette.foreground).opacity(unlocked ? 1.0 : 0.45))
                .multilineTextAlignment(.center)
            Text(achievement.achievementDescription)
                .font(.system(size: 11))
                .foregroundColor(Color(hex: palette.foreground).opacity(unlocked ? 0.7 : 0.4))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(Color(hex: palette.headerBackground).opacity(unlocked ? 1.0 : 0.55))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

/// The pet itself: a small round cat built purely from SwiftUI shapes
/// (circles, capsules, triangles) in muted galaxy purple. Its eyes and
/// "breathing" animation speed follow the mood.
private struct NuPetView: View {
    let mood: NuPetMood

    @State private var isBreathingIn: Bool = false

    private var bodyColor: Color { Color(red: 0.478, green: 0.435, blue: 0.659) }
    private var bellyColor: Color { Color(red: 0.639, green: 0.596, blue: 0.792) }
    private var innerEarColor: Color { Color(red: 0.796, green: 0.639, blue: 0.722) }
    private var darkDetail: Color { Color(red: 0.208, green: 0.188, blue: 0.302) }

    var body: some View {
        ZStack {
            // Tail curling out from behind the body.
            Capsule()
                .fill(bodyColor)
                .frame(width: 74, height: 20)
                .rotationEffect(.degrees(-24))
                .offset(x: 62, y: 52)

            // Body.
            Ellipse()
                .fill(bodyColor)
                .frame(width: 118, height: 96)
                .offset(y: 34)

            // Belly patch.
            Ellipse()
                .fill(bellyColor)
                .frame(width: 62, height: 50)
                .offset(y: 48)

            // Ears (triangles) behind the head.
            ear
                .offset(x: -40, y: -52)
            ear
                .scaleEffect(x: -1, y: 1)
                .offset(x: 40, y: -52)

            // Head.
            Circle()
                .fill(bodyColor)
                .frame(width: 108, height: 108)
                .offset(y: -16)

            // Inner ears.
            Circle()
                .fill(innerEarColor)
                .frame(width: 16, height: 16)
                .offset(x: -40, y: -56)
            Circle()
                .fill(innerEarColor)
                .frame(width: 16, height: 16)
                .offset(x: 40, y: -56)

            // Blush.
            Ellipse()
                .fill(innerEarColor.opacity(0.55))
                .frame(width: 18, height: 10)
                .offset(x: -34, y: -2)
            Ellipse()
                .fill(innerEarColor.opacity(0.55))
                .frame(width: 18, height: 10)
                .offset(x: 34, y: -2)

            eyes

            // Nose.
            Ellipse()
                .fill(innerEarColor)
                .frame(width: 10, height: 7)
                .offset(y: -6)

            // Whiskers.
            whiskers(side: -1)
            whiskers(side: 1)

            if mood == .sleepy {
                Text("Z")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(bellyColor)
                    .offset(x: 52, y: -74)
                Text("z")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(bellyColor.opacity(0.75))
                    .offset(x: 64, y: -62)
            }
        }
        .scaleEffect(isBreathingIn ? 1.03 : 0.99)
        .onAppear {
            withAnimation(
                .easeInOut(duration: mood == .sleepy ? 2.2 : 1.4)
                    .repeatForever(autoreverses: true)
            ) {
                isBreathingIn = true
            }
        }
    }

    private var ear: some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 26))
            path.addLine(to: CGPoint(x: 15, y: 0))
            path.addLine(to: CGPoint(x: 30, y: 26))
            path.closeSubpath()
        }
        .fill(bodyColor)
        .frame(width: 30, height: 26)
    }

    @ViewBuilder
    private var eyes: some View {
        if mood == .sleepy {
            // Closed eyes: two gentle downward capsules.
            HStack(spacing: 30) {
                Capsule().fill(darkDetail).frame(width: 16, height: 3.5)
                Capsule().fill(darkDetail).frame(width: 16, height: 3.5)
            }
            .offset(y: -22)
        } else {
            HStack(spacing: 30) {
                eyeDot
                eyeDot
            }
            .offset(y: -22)
        }
    }

    private var eyeDot: some View {
        ZStack {
            Circle()
                .fill(darkDetail)
                .frame(width: 13, height: 13)
            Circle()
                .fill(Color.white)
                .frame(width: 4.5, height: 4.5)
                .offset(x: 2.5, y: -2.5)
        }
    }

    private func whiskers(side: CGFloat) -> some View {
        VStack(spacing: 7) {
            Capsule()
                .fill(darkDetail.opacity(0.5))
                .frame(width: 22, height: 1.6)
                .rotationEffect(.degrees(Double(side) * 6))
            Capsule()
                .fill(darkDetail.opacity(0.5))
                .frame(width: 22, height: 1.6)
                .rotationEffect(.degrees(Double(side) * -6))
        }
        .offset(x: side * 52, y: -6)
    }
}
