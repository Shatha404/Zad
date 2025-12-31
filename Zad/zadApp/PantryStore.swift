//
//  PantryStore.swift
//  test1
//
//  Created by shatha alyousef on 08/07/1447 AH.
//
import Foundation
import SwiftUI
import Combine

final class PantryStore: ObservableObject {

    @AppStorage("pantry_items_data") private var savedItemsData: Data = Data()

    @Published var items: [PantryItem] = []   // ✅ remove private(set) so PantryScreen can update through store funcs

    init() {
        load()
    }

    func load() {
        if let decoded = try? JSONDecoder().decode([PantryItem].self, from: savedItemsData) {
            items = decoded
        } else {
            items = []
        }
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(items) {
            savedItemsData = encoded
        }
    }

    func add(_ item: PantryItem) {
        items.append(item)
        save()
    }

    func delete(id: UUID) {
        items.removeAll { $0.id == id }
        save()
    }

    func changeQty(id: UUID, delta: Int) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].quantity = max(0, items[i].quantity + delta)
        save()
    }

    func restock(id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].showAlertDot = false
        if items[i].quantity == 0 { items[i].quantity = 1 }
        save()
    }

    func updateExpiry(id: UUID, date: Date) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        let f = DateFormatter()
        f.dateFormat = "dd MMM yyyy"
        items[i].expiryText = f.string(from: date)
        items[i].showAlertDot = date < Date()
        save()
    }

    var availableIngredientNames: [String] {
        items
            .filter { $0.quantity > 0 }
            .map { $0.name.lowercased() }
    }
}
