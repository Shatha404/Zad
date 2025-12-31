//
//  recipeView.swift
//  test1
//
//  Created by shatha alyousef on 04/07/1447 AH.
//
//
//  RecipeView.swift
//  test1
//

import SwiftUI

struct RecipeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var pantryStore: PantryStore

    @State private var recipes: [Recipe] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var expandedRecipeID: UUID? = nil

    private let aiService = AIRecipeService()

    var body: some View {
        let pantry = pantryStore.availableIngredientNames

        ZStack {
            Color(red: 0.98, green: 0.96, blue: 0.92).ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    header

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Based on your items, here are some recipes for you!")
                            .font(.system(size: 16))
                        Rectangle().fill(Color.primary.opacity(0.2)).frame(height: 1)
                    }

                    // Pantry empty
                    if pantry.isEmpty {
                        Text("Your pantry is empty. Add items first 🙂")
                            .foregroundStyle(.secondary)
                            .padding(.top, 20)
                    } else {
                        // Loading
                        if isLoading {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text("Thinking… 👩‍🍳🤖")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 12)
                        }

                        // Error
                        if let errorMessage {
                            Text(errorMessage)
                                .foregroundStyle(.red)
                                .padding(.vertical, 8)
                        }

                        // Results
                        if !isLoading && recipes.isEmpty && errorMessage == nil {
                            Text("No recipes matched yet. Try adding more items 🙂")
                                .foregroundStyle(.secondary)
                                .padding(.top, 20)
                        } else {
                            ForEach(recipes) { recipe in
                                recipeCard(recipe)
                            }
                        }
                    }

                    Spacer(minLength: 20)
                }
                .padding(24)
            }
            .refreshable {
                await loadRecipesWithAI(force: true)
            }
        }
        .navigationBarBackButtonHidden(true)
        .task {
            // Ensure pantry is loaded, then generate once.
            pantryStore.load()
            await loadRecipesWithAI(force: true)
        }
        .onReceive(pantryStore.$items) { _ in
            // Regenerate when pantry changes (add/remove/qty)
            Task { await loadRecipesWithAI(force: false) }
        }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                        .bold()
                        .foregroundStyle(.black)
                    Text("Recipe")
                        .font(.system(size: 22))
                }
                .foregroundStyle(Color(red: 0.0, green: 0.50, blue: 0.60))
            }
            .buttonStyle(.plain)

            Spacer()
        }
    }

    // MARK: - AI Loading

    private func loadRecipesWithAI(force: Bool) async {
        let pantry = pantryStore.availableIngredientNames
        guard !pantry.isEmpty else {
            recipes = []
            errorMessage = nil
            isLoading = false
            return
        }

        // Avoid spamming AI calls when user is tapping +/-
        if !force, isLoading { return }

        isLoading = true
        errorMessage = nil

        do {
            let result = try await aiService.generateRecipes(from: pantry)
            recipes = result
        } catch {
            recipes = []
            errorMessage = "Could not generate recipes right now. Check your internet / API key."
            print("AI error:", error)
        }

        isLoading = false
    }

    // MARK: - Cards

    private func recipeCard(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 12) {

            // Title row
            HStack {
                Text(recipe.title)
                    .font(.system(size: 20, weight: .semibold))
                Spacer()
                Text("\(recipe.matchScore)/\(recipe.ingredients.count)")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.6))
                    .clipShape(Capsule())
            }

            // Ingredients
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Ingredients")
                        .font(.system(size: 18, weight: .semibold))
                    Spacer()
                    Image(systemName: expandedRecipeID == recipe.id ? "chevron.up" : "chevron.down")
                        .font(.system(size: 16, weight: .semibold))
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.6)))
                        .onTapGesture {
                            withAnimation(.easeInOut) {
                                expandedRecipeID = (expandedRecipeID == recipe.id) ? nil : recipe.id
                            }
                        }
                }

                if expandedRecipeID == recipe.id {
                    let cols = [GridItem(.adaptive(minimum: 90), spacing: 8)]
                    LazyVGrid(columns: cols, alignment: .leading, spacing: 8) {
                        ForEach(recipe.ingredients, id: \.self) { ing in
                            IngredientChip(title: ing.capitalized)
                        }
                    }
                }
            }

            // Steps
            VStack(alignment: .leading, spacing: 8) {
                Text("Method")
                    .font(.system(size: 18, weight: .semibold))

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { idx, step in
                        StepRow(index: idx + 1, text: step)
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.82, green: 0.94, blue: 0.88))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

// MARK: - Components

private struct IngredientChip: View {
    var title: String

    var body: some View {
        Text(title)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Color(red: 0.35, green: 0.20, blue: 0.05))
            .padding(.vertical, 4)
            .padding(.horizontal, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(red: 1.0, green: 0.89, blue: 0.745))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color(red: 0.95, green: 0.65, blue: 0.30), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 2)
    }
}

private struct StepRow: View {
    var index: Int
    var text: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(index).")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.6))
        )
    }
}

#Preview {
    RecipeView()
        .environmentObject(PantryStore())
}

