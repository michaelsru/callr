import SwiftUI

// MARK: - Company Selection View
struct CompanySelectionView: View {
    @EnvironmentObject var appViewModel: CallrAppViewModel
    @StateObject private var viewModel = CompanySelectionViewModel()
    @State private var showingIntentInput = false
    @State private var selectedCompany: Company?
    @State private var userIntent = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search Bar
                SearchBar(text: $viewModel.searchText)
                    .padding(.horizontal)
                    .padding(.top, 8)
                
                // Category Filter
                CategoryFilterView(selectedCategory: $viewModel.selectedCategory)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                
                // Companies List
                if viewModel.isLoading {
                    LoadingView()
                } else {
                    CompaniesListView(
                        companies: viewModel.filteredCompanies,
                        selectedCompany: $selectedCompany,
                        onCompanySelected: { company in
                            selectedCompany = company
                            showingIntentInput = true
                        }
                    )
                }
            }
            .navigationTitle("Select Company")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showingIntentInput) {
            IntentInputView(
                company: selectedCompany,
                userIntent: $userIntent,
                onStartCall: { intent in
                    if let company = selectedCompany {
                        Task {
                            await appViewModel.startCall(company: company, userIntent: intent)
                        }
                    }
                }
            )
        }
    }
}

// MARK: - Search Bar
struct SearchBar: View {
    @Binding var text: String
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            
            TextField("Search companies...", text: $text)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
    }
}

// MARK: - Category Filter View
struct CategoryFilterView: View {
    @Binding var selectedCategory: CompanyCategory?
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                CategoryButton(
                    title: "All",
                    isSelected: selectedCategory == nil
                ) {
                    selectedCategory = nil
                }
                
                ForEach(CompanyCategory.allCases, id: \.self) { category in
                    CategoryButton(
                        title: category.rawValue,
                        isSelected: selectedCategory == category
                    ) {
                        selectedCategory = category
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Category Button
struct CategoryButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(isSelected ? Color.accentColor : Color(.systemGray5))
                )
                .foregroundColor(isSelected ? .white : .primary)
        }
    }
}

// MARK: - Companies List View
struct CompaniesListView: View {
    let companies: [Company]
    @Binding var selectedCompany: Company?
    let onCompanySelected: (Company) -> Void
    
    var body: some View {
        List(companies) { company in
            CompanyRowView(company: company) {
                onCompanySelected(company)
            }
        }
        .listStyle(PlainListStyle())
    }
}

// MARK: - Company Row View
struct CompanyRowView: View {
    let company: Company
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(company.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text(company.phoneNumber)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(company.category.rawValue)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.accentColor.opacity(0.2))
                            )
                            .foregroundColor(.accentColor)
                        
                        if company.averageWaitTime > 0 {
                            Text("~\(Int(company.averageWaitTime/60)) min wait")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Supported Intents
                if !company.supportedIntents.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(company.supportedIntents.prefix(3)) { intent in
                                Text(intent.name)
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color(.systemGray6))
                                    )
                                    .foregroundColor(.secondary)
                            }
                            
                            if company.supportedIntents.count > 3 {
                                Text("+\(company.supportedIntents.count - 3) more")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.horizontal, 1)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Intent Input View
struct IntentInputView: View {
    let company: Company?
    @Binding var userIntent: String
    let onStartCall: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                if let company = company {
                    VStack(spacing: 12) {
                        Text("What do you want to do?")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("with \(company.name)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top)
                    
                    // Intent Input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Describe your request:")
                            .font(.headline)
                        
                        TextField("e.g., Cancel service, Get technical support, Check billing...", text: $userIntent, axis: .vertical)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .lineLimit(3...6)
                    }
                    
                    // Suggested Intents
                    if !company.supportedIntents.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Common requests:")
                                .font(.headline)
                            
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 8) {
                                ForEach(company.supportedIntents) { intent in
                                    Button(intent.name) {
                                        userIntent = intent.description
                                    }
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color(.systemGray6))
                                    )
                                    .foregroundColor(.primary)
                                }
                            }
                        }
                    }
                    
                    Spacer()
                    
                    // Start Call Button
                    Button("Start Call") {
                        onStartCall(userIntent)
                        dismiss()
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(userIntent.isEmpty ? Color.gray : Color.accentColor)
                    )
                    .disabled(userIntent.isEmpty)
                }
            }
            .padding()
            .navigationTitle("Intent")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") {
                    dismiss()
                }
            )
        }
    }
}

#Preview {
    CompanySelectionView()
        .environmentObject(CallrAppViewModel())
}
