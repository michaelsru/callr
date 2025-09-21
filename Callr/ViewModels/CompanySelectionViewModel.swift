import Foundation
import Combine

// MARK: - Company Selection ViewModel
@MainActor
class CompanySelectionViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var companies: [Company] = []
    @Published var filteredCompanies: [Company] = []
    @Published var searchText = ""
    @Published var selectedCategory: CompanyCategory?
    @Published var selectedCompany: Company?
    @Published var userIntent = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    init() {
        setupBindings()
        loadCompanies()
    }
    
    // MARK: - Public Methods
    func searchCompanies(_ query: String) {
        searchText = query
        
        if query.isEmpty {
            filteredCompanies = companies
        } else {
            filteredCompanies = companies.filter { company in
                company.name.localizedCaseInsensitiveContains(query) ||
                company.phoneNumber.contains(query) ||
                company.supportedIntents.contains { intent in
                    intent.name.localizedCaseInsensitiveContains(query) ||
                    intent.keywords.contains { keyword in
                        keyword.localizedCaseInsensitiveContains(query)
                    }
                }
            }
        }
    }
    
    func filterByCategory(_ category: CompanyCategory?) {
        selectedCategory = category
        
        if let category = category {
            filteredCompanies = companies.filter { $0.category == category }
        } else {
            filteredCompanies = companies
        }
        
        // Apply search filter if active
        if !searchText.isEmpty {
            searchCompanies(searchText)
        }
    }
    
    func selectCompany(_ company: Company) {
        selectedCompany = company
    }
    
    func clearSelection() {
        selectedCompany = nil
        userIntent = ""
    }
    
    func getSuggestedIntents(for company: Company) -> [Intent] {
        return company.supportedIntents
    }
    
    func validateSelection() -> Bool {
        return selectedCompany != nil && !userIntent.isEmpty
    }
    
    // MARK: - Private Methods
    private func setupBindings() {
        // Bind search text changes
        $searchText
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] query in
                self?.searchCompanies(query)
            }
            .store(in: &cancellables)
        
        // Bind category changes
        $selectedCategory
            .sink { [weak self] category in
                self?.filterByCategory(category)
            }
            .store(in: &cancellables)
    }
    
    private func loadCompanies() {
        isLoading = true
        
        // Load companies from local storage or API
        // This is a simplified implementation with sample data
        companies = createSampleCompanies()
        filteredCompanies = companies
        
        isLoading = false
    }
    
    private func createSampleCompanies() -> [Company] {
        return [
            Company(
                name: "Verizon Wireless",
                phoneNumber: "1-800-922-0204",
                category: .telecommunications,
                supportedIntents: [
                    Intent(name: "Cancel Service", description: "Cancel wireless service", keywords: ["cancel", "terminate", "disconnect"]),
                    Intent(name: "Technical Support", description: "Get technical help", keywords: ["technical", "support", "help", "issue"]),
                    Intent(name: "Billing", description: "Billing questions", keywords: ["bill", "payment", "charge", "cost"])
                ],
                menuPatterns: [
                    MenuPattern(
                        level: 1,
                        prompt: "Press 1 for sales, Press 2 for support, Press 3 for billing",
                        options: [
                            MenuOption(digit: "1", description: "Sales", keywords: ["sales", "new", "upgrade"], nextLevel: 2),
                            MenuOption(digit: "2", description: "Support", keywords: ["support", "help", "technical"], nextLevel: 2),
                            MenuOption(digit: "3", description: "Billing", keywords: ["billing", "payment", "bill"], nextLevel: 2)
                        ]
                    )
                ],
                averageWaitTime: 120
            ),
            Company(
                name: "Bank of America",
                phoneNumber: "1-800-432-1000",
                category: .banking,
                supportedIntents: [
                    Intent(name: "Account Balance", description: "Check account balance", keywords: ["balance", "account", "money"]),
                    Intent(name: "Dispute Charge", description: "Dispute a charge", keywords: ["dispute", "charge", "fraud", "unauthorized"]),
                    Intent(name: "Lost Card", description: "Report lost or stolen card", keywords: ["lost", "stolen", "card", "replace"])
                ],
                averageWaitTime: 180
            ),
            Company(
                name: "Comcast",
                phoneNumber: "1-800-934-6489",
                category: .utilities,
                supportedIntents: [
                    Intent(name: "Service Outage", description: "Report service outage", keywords: ["outage", "down", "not working", "internet"]),
                    Intent(name: "Schedule Service", description: "Schedule technician visit", keywords: ["schedule", "technician", "appointment", "visit"]),
                    Intent(name: "Cancel Service", description: "Cancel cable/internet service", keywords: ["cancel", "disconnect", "terminate"])
                ],
                averageWaitTime: 240
            ),
            Company(
                name: "Apple Support",
                phoneNumber: "1-800-275-2273",
                category: .retail,
                supportedIntents: [
                    Intent(name: "Device Repair", description: "Repair or replace device", keywords: ["repair", "broken", "damaged", "replace"]),
                    Intent(name: "Technical Support", description: "Get technical help", keywords: ["technical", "help", "issue", "problem"]),
                    Intent(name: "Warranty", description: "Warranty questions", keywords: ["warranty", "coverage", "guarantee"])
                ],
                averageWaitTime: 90
            ),
            Company(
                name: "United Airlines",
                phoneNumber: "1-800-864-8331",
                category: .other,
                supportedIntents: [
                    Intent(name: "Flight Change", description: "Change or cancel flight", keywords: ["change", "cancel", "flight", "reschedule"]),
                    Intent(name: "Seat Selection", description: "Select or change seat", keywords: ["seat", "upgrade", "premium"]),
                    Intent(name: "Baggage", description: "Baggage questions", keywords: ["baggage", "luggage", "lost", "delayed"])
                ],
                averageWaitTime: 300
            )
        ]
    }
}
