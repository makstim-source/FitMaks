import SwiftUI
import SwiftData

struct EditEntryView: View {
    @Bindable var entry: FoodEntry
    var onSave: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Edit Details")
                    .font(.headline)
                    .foregroundColor(.appText)
                Spacer()
                Button(action: onSave) {
                    // the sheet's one action: the flat CTA colour
                    Text("Done")
                        .fontWeight(.bold)
                        .foregroundColor(.dataKcal)
                }
            }
            .padding(.bottom, 10)

            VStack(alignment: .leading, spacing: 15) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("FOOD NAME")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.appMuted)

                    TextField("Enter name", text: $entry.name, axis: .vertical)
                        .lineLimit(1...3)
                        .foregroundColor(.appText)
                        .padding(10)
                        .background(Color.appElevated)
                        .cornerRadius(8)
                }

                VStack(alignment: .leading, spacing: 5) {
                    // the metric's colour on its small label; the number is text
                    Text("CALORIES (KCAL)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.dataKcal)

                    TextField("0", value: $entry.calories, format: .number)
                        .keyboardType(.decimalPad)
                        .foregroundColor(.appText)
                        .padding(10)
                        .background(Color.appElevated)
                        .cornerRadius(8)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("PROTEIN (G)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.dataProtein)

                    TextField("0", value: $entry.protein, format: .number)
                        .keyboardType(.decimalPad)
                        .foregroundColor(.appText)
                        .padding(10)
                        .background(Color.appElevated)
                        .cornerRadius(8)
                }
            }
        }
        .padding(25)
        .background(Color.appBackgroundMid)
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.appBorder, lineWidth: 1)
        )
        .padding(.horizontal, 30)
    }
}
