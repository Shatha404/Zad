///
//  HomeView.swift
//  test1
//
//  Created by shatha alyousef on 02/07/1447 AH.
//

import SwiftUI
import Foundation
import UserNotifications

// MARK: - Model
// أضفنا Codable هنا لنتمكن من حفظ البيانات
struct ShoppingItem: Identifiable, Equatable, Codable {
    var id = UUID()
    var name: String
    var isDone: Bool = false
}

// MARK: - Home

struct HomeView: View {

    @AppStorage("grocery_weekday") private var groceryWeekday: Int = 7

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:
            return " Good morning ☀️.."
        case 12..<17:
            return " Good afternoon 🌤 .."
        case 17..<22:
            return " Good evening 🌆 .. "
        default:
            return " Good night 🌙 .."
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 19) {

                    HStack(spacing: 5) {
                        Text(greeting)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Color.black.opacity(0.9))
                        Spacer()
                    }
                    .padding(.top, -22)

                    DaysLeftCard(groceryWeekday: $groceryWeekday)

                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 14),
                                  GridItem(.flexible(), spacing: 14)],
                        spacing: 14
                    ) {
                        NavigationLink { PantryScreen() } label: {
                            FeatureCard(
                                title: "Pantry",
                                systemImage: "archivebox.fill",
                                subtitle: "Manage items",
                                backgroundColor: Color(red: 1.0, green: 0.89, blue: 0.745),
                                iconColor: Color.orange
                            )
                            .frame(height: 128)
                        }
                        .buttonStyle(PressScaleButtonStyle())

                        NavigationLink { RecipeView() } label: {
                            FeatureCard(
                                title: "Recipe",
                                systemImage: "fork.knife",
                                subtitle: "Pick a meal",
                                backgroundColor: Color(red: 1.0, green: 0.89, blue: 0.745),
                                iconColor: Color.orange,
                                iconBackgroundColor: Color(red: 1.0, green: 0.90, blue: 0.74)
                            )
                            .foregroundStyle(Color(red: 1.0, green: 0.90, blue: 0.740))
                            .frame(height: 128)
                        }
                        .buttonStyle(PressScaleButtonStyle())
                    }

                    ShoppingListCard()
                    ExpiredItemsCard()
                }
            }
            .padding(.horizontal)
            .scrollIndicators(.hidden)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Pantry Hup")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color(red: 0.0, green: 0.50, blue: 0.60))
                }
            }
            .background(Color(red: 0.98, green: 0.96, blue: 0.92))
        }
        .navigationBarBackButtonHidden(true)
    }
}

// MARK: - Press animation

struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

// MARK: - Days Left Card

struct DaysLeftCard: View {

    @Binding var groceryWeekday: Int
    private let cal = Calendar.current

    @State private var pendingWeekday: Int = 7
    @State private var showConfirm = false

    var body: some View {
        let today = cal.startOfDay(for: Date())
        let daysLeft = computeDaysLeft(from: today, toWeekday: groceryWeekday)

        let labels = satFirstSymbols()
        let values = satFirstWeekdayValues()
        let todayIdx = satFirstIndex(for: cal.component(.weekday, from: today))

        let activeCount = min(max(daysLeft, 0), 7)
        let activeSet = Set((0..<activeCount).map { (todayIdx + $0) % 7 })

        HStack(spacing: 16) {
            VStack(spacing: 6) {
                Text("Grocery day")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color(red: 0.22, green: 0.50, blue: 0.41).opacity(0.8))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true).padding(8)
                
                RingView(daysLeft: daysLeft)
                    .frame(width: 75, height: 75)
            }
 
            GeometryReader { geo in
                let spacing: CGFloat = 10
                let cols: CGFloat = 4
                let available = geo.size.width
                let raw = (available - (cols - 1) * spacing) / cols
                let bubbleW = min(max(raw, 45), 60)

                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(bubbleW), spacing: spacing), count: 4),
                    alignment: .leading,
                    spacing: 10
                ) {
                    ForEach(0..<7, id: \.self) { i in
                        let dayValue = values[i]
                        DayBubble(
                            title: labels[i],
                            isToday: i == todayIdx,
                            isActive: activeSet.contains(i),
                            isSelected: dayValue == groceryWeekday
                        )
                        .frame(width: bubbleW, height: 34)
                        .onTapGesture {
                            pendingWeekday = dayValue
                            showConfirm = true
                        }
                    }
                }
            }
            .frame(height: 78)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 140)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 0.84, green: 0.95, blue: 0.90))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.7), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 6)
        .alert("Grocery day", isPresented: $showConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Select") {
                groceryWeekday = pendingWeekday
            }
        } message: {
            Text("Do you want to select \(fullWeekdayName(pendingWeekday)) as grocery shopping day?")
        }
    }

    private func computeDaysLeft(from today: Date, toWeekday weekday: Int) -> Int {
        var comps = DateComponents()
        comps.weekday = weekday
        let next = cal.nextDate(
            after: today.addingTimeInterval(-1),
            matching: comps,
            matchingPolicy: .nextTimePreservingSmallerComponents
        ) ?? today
        let end = cal.startOfDay(for: next)
        let diff = cal.dateComponents([.day], from: today, to: end).day ?? 0
        return max(diff, 0)
    }

    private func satFirstSymbols() -> [String] {
        let s = cal.shortWeekdaySymbols
        return [s[6], s[0], s[1], s[2], s[3], s[4], s[5]]
    }

    private func satFirstWeekdayValues() -> [Int] {
        [7, 1, 2, 3, 4, 5, 6]
    }

    private func satFirstIndex(for weekday: Int) -> Int {
        if weekday == 7 { return 0 }
        return weekday
    }

    private func fullWeekdayName(_ weekday: Int) -> String {
        let symbols = cal.weekdaySymbols
        let idx = max(1, min(7, weekday)) - 1
        return symbols[idx]
    }
}

private struct RingView: View {
    let daysLeft: Int
    var body: some View {
        let progress = ringProgress(daysLeft: daysLeft)
        ZStack {
            Circle().fill(Color.white.opacity(0.95))
            Circle()
                .stroke(Color(red: 0.31, green: 0.70, blue: 0.57).opacity(0.25), lineWidth: 10)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    Color(red: 0.31, green: 0.70, blue: 0.57),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(daysLeft)")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Color(red: 0.22, green: 0.50, blue: 0.41))
                Text("days left")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.22, green: 0.50, blue: 0.41))
            }
        }
    }
    private func ringProgress(daysLeft: Int) -> CGFloat {
        let clamped = min(max(daysLeft, 0), 7)
        return CGFloat(7 - clamped) / 7.0
    }
}

private struct DayBubble: View {
    let title: String
    let isToday: Bool
    let isActive: Bool
    let isSelected: Bool

    var body: some View {
        let textColor: Color = {
            if isSelected { return Color.black }
            if isToday { return Color.black.opacity(0.45) }
            if isActive { return Color.black.opacity(0.85) }
            return Color.black.opacity(0.45)
        }()
        let backgroundFill: Color = {
            if isSelected || isToday { return Color.white }
            if isActive { return Color.white }
            return Color.white.opacity(0.38)
        }()
        let borderColor: Color = {
            if isSelected { return Color(red: 0.31, green: 0.70, blue: 0.57) }
            if isToday { return Color.gray.opacity(0.35) }
            return Color.clear
        }()
        let borderWidth: CGFloat = isSelected ? 3 : (isToday ? 2 : 0)

        return Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 14).fill(backgroundFill))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(borderColor, lineWidth: borderWidth))
    }
}

// MARK: - Feature Cards

struct FeatureCard: View {
    let title: String
    let systemImage: String
    var subtitle: String? = nil
    var backgroundColor: Color = .white
    var iconColor: Color = Color(red: 0.22, green: 0.50, blue: 0.41)
    var iconBackgroundColor: Color = Color(red: 0.84, green: 0.95, blue: 0.90)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: systemImage)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.6)))
                    .shadow(color: Color.black.opacity(0.19), radius: 12, x: 0, y: 6)
                Spacer()
            }
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.88))
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.black.opacity(0.55))
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.12), radius: 12, x: 0, y: 6)
    }
}

// MARK: - Shopping List (Updated with Persistence)

struct ShoppingListCard: View {
    // استخدمنا AppStorage لحفظ الداتا بشكل دائم
    @AppStorage("saved_shopping_items_data") private var savedItemsData: Data = Data()
    
    @State private var items: [ShoppingItem] = []
    @State private var newItemName: String = ""
    @State private var showAddField: Bool = false
    @State private var isExpanded: Bool = true
    @State private var itemPendingDeletion: ShoppingItem? = nil
    @State private var showDeleteAlert: Bool = false

    private let maxListHeight: CGFloat = 260

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.spring()) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .foregroundStyle(Color.black.opacity(0.55))
                    Text("Shopping List")
                        .font(.headline)
                        .foregroundStyle(Color.black.opacity(0.88))
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded && !showAddField {
                HStack {
                    Spacer()
                    Button {
                        withAnimation(.spring()) { showAddField = true }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Color(red: 0.22, green: 0.50, blue: 0.41))
                    }
                    .buttonStyle(.plain)
                }
            }

            if isExpanded {
                List {
                    ForEach($items) { $item in
                        HStack {
                            Text("• \(item.name)")
                                .strikethrough(item.isDone, color: .black.opacity(0.45))
                                .foregroundStyle(item.isDone ? Color.black.opacity(0.45) : Color.black.opacity(0.85))

                            Spacer()

                            Button {
                                item.isDone.toggle()
                                saveItems() // حفظ التغيير فوراً
                            } label: {
                                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(Color.blue)
                            }
                            .buttonStyle(.borderless)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                itemPendingDeletion = item
                                showDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .frame(height: items.isEmpty ? 20 : min(CGFloat(items.count) * 56, maxListHeight))

                if showAddField {
                    HStack(spacing: 8) {
                        TextField("e.g. Eggs", text: $newItemName)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit(addItem)

                        Button(action: addItem) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color(red: 0.22, green: 0.50, blue: 0.41))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 6)
        .onAppear(perform: loadItems) // استرجاع البيانات عند التشغيل
        .alert("Delete Item?", isPresented: $showDeleteAlert, presenting: itemPendingDeletion) { pending in
            Button("Delete", role: .destructive) {
                delete(pending)
                itemPendingDeletion = nil
            }
            Button("Cancel", role: .cancel) {
                itemPendingDeletion = nil
            }
        } message: { pending in
            Text("Are you sure you want to delete \(pending.name)?")
        }
    }

    private func addItem() {
        let trimmed = newItemName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.append(ShoppingItem(name: trimmed))
        saveItems() // حفظ
        newItemName = ""
        withAnimation(.spring()) { showAddField = false }
    }

    private func delete(_ item: ShoppingItem) {
        items.removeAll { $0.id == item.id }
        saveItems() // حفظ بعد الحذف
    }

    private func saveItems() {
        if let encoded = try? JSONEncoder().encode(items) {
            savedItemsData = encoded
        }
    }

    private func loadItems() {
        if let decoded = try? JSONDecoder().decode([ShoppingItem].self, from: savedItemsData) {
            items = decoded
        }
    }
}

// MARK: - Expired Items

struct ExpiredItemsCard: View {
    @State private var isExpanded = false
    @AppStorage("pantry_items_data") private var savedItemsData: Data = Data()

    private var expiredItems: [PantryItem] {
        guard let decoded = try? JSONDecoder().decode([PantryItem].self, from: savedItemsData) else {
            return []
        }
        return decoded.filter { $0.showAlertDot && $0.expiryText != "Set Date" }
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring()) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .foregroundStyle(Color.black.opacity(0.55))
                    Text("Expired items")
                        .font(.headline)
                        .foregroundStyle(Color.black.opacity(0.88))
                    Spacer()
                }
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    if expiredItems.isEmpty {
                        Text("• No expired items ")
                    } else {
                        ForEach(expiredItems) { item in
                            Text("• \(item.name) (\(item.expiryText))")
                        }
                    }
                }
                .font(.subheadline)
                .foregroundStyle(Color.black.opacity(0.75))
                .padding([.horizontal, .bottom], 16)
            }
        }
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 6)
    }
}
