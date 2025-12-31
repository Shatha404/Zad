import SwiftUI
import AVFoundation

enum PantryTap: String, CaseIterable, Codable {
    case available
    case notAvailable
    case expired
}

struct PantryItem: Identifiable, Codable {
    var id = UUID()
    let name: String
    var quantity: Int
    var expiryText: String
    var showAlertDot: Bool
}

struct PantryScreen: View {
    @Environment(\.dismiss) private var dismiss
    @State private var expandedID: UUID? = nil
    @State private var selectedTab: PantryTap = .available
    @State private var showManualAdd = false
    @State private var showCameraScanner = false
    @State private var scannedBarcode = ""
    @State private var isLoading = false
    
    @State private var showDateEditor = false
    @State private var editingItemID: UUID? = nil
    @State private var tempDate = Date()
    
    @EnvironmentObject private var pantryStore: PantryStore


    private var filteredItems: [PantryItem] {
        switch selectedTab {
        case .available:
            return pantryStore.items.filter { $0.quantity > 0 && (!$0.showAlertDot || $0.expiryText == "Set Date") }
        case .notAvailable:
            return pantryStore.items.filter { $0.quantity == 0 }
        case .expired:
            return pantryStore.items.filter { $0.showAlertDot && $0.quantity > 0 && $0.expiryText != "Set Date" }
        }
    }


    private var emptyStateText: String {
        switch selectedTab {
        case .available: return "Oh no! nothing is available."
        case .notAvailable: return "All good everything is available !"
        case .expired: return "All good nothing Expired."
        }
    }

    private var emptyStateImage: String {
        switch selectedTab {
        case .available: return "SadFarret"
        case .notAvailable, .expired: return "HappyFarret"
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.98, green: 0.96, blue: 0.92).ignoresSafeArea()

                VStack {
                    // مؤشر التحميل عند استخدام الـ API
                    if isLoading {
                        ProgressView("Searching for product...")
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                            .shadow(radius: 5)
                    }

                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "chevron.left").bold()
                                Text("Pantry")
                                    .font(.system(size: 22))
                                    .foregroundStyle(Color(red: 0.0, green: 0.50, blue: 0.60))
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Menu {
                            Button { showManualAdd = true } label: { Label("Add Manually", systemImage: "square.and.pencil") }
                            Button { showCameraScanner = true } label: { Label("Scan Items", systemImage: "barcode.viewfinder") }
                        } label: {
                            HStack(spacing: 6) {
                                Text("Add").foregroundColor(.black)
                                Image(systemName: "plus.circle").foregroundColor(.black)
                            }
                            .padding(8)
                            .background(Color.white.opacity(0.5))
                            .cornerRadius(10)
                        }
                    }
                    .padding(.top, 12)

                    HStack(spacing: 12) {
                        TabButton(title: "Available", tab: .available, selectedTab: $selectedTab)
                        TabButton(title: "Out Of Stock", tab: .notAvailable, selectedTab: $selectedTab)
                        TabButton(title: "Expired", tab: .expired, selectedTab: $selectedTab)
                    }.padding(.top, 30)

                    VStack {
                        if filteredItems.isEmpty {
                            VStack(spacing: 30) {
                                Text(emptyStateText).font(.system(size: 20, weight: .medium)).foregroundColor(.black).multilineTextAlignment(.center)
                                Image(emptyStateImage).resizable().scaledToFit().frame(width: 280, height: 280)
                            }.padding(.top, 80)
                        } else {
                            ScrollView {
                                VStack(spacing: 16) {
                                    ForEach(filteredItems) { item in
                                        expandedItemCard(item: item)
                                    }
                                }.padding(.top, 10)
                            }
                        }
                    }
                    Spacer()
                }.padding()
            }
            .sheet(isPresented: $showManualAdd) {
                ManualAddView()
                    .environmentObject(pantryStore)
            }

            .sheet(isPresented: $showCameraScanner) {
                scannerSheet
            }
            .sheet(isPresented: $showDateEditor) {
                VStack(spacing: 20) {
                    Text("Edit Expiry Date").font(.headline).padding(.top)
                    DatePicker("", selection: $tempDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                    Button("Save Date") {
                        updateItemDate()
                        showDateEditor = false
                    }
                    .padding().frame(maxWidth: .infinity).background(Color.orange).foregroundColor(.white).cornerRadius(10).padding(.horizontal)
                    Spacer()
                }
                .presentationDetents([.medium, .large])
            }
        }.navigationBarBackButtonHidden(true)
    }

    private var scannerSheet: some View {
        VStack {
            HStack { Spacer(); Button("Cancel") { showCameraScanner = false }.padding() }
            Text("Align barcode inside the frame").font(.headline)
            BarcodeScannerView(scannedCode: $scannedBarcode).frame(height: 400).cornerRadius(20).padding()
            Spacer()
        }
        .presentationDetents([.medium])
        .onChange(of: scannedBarcode) { newValue in
            if !newValue.isEmpty {
                handleScannedBarcode(newValue)
                showCameraScanner = false
            }
        }
    }

    private func expandedItemCard(item: PantryItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { withAnimation { expandedID = (expandedID == item.id) ? nil : item.id } } label: {
                HStack {
                    Text(item.name).font(.system(size: 18, weight: .semibold))
                    
                    // تنبيه بجانب الاسم إذا كان التاريخ غير مضاف
                    if item.expiryText == "Set Date" {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(.red)
                            .font(.system(size: 14))
                    }
                    
                    Spacer()
                    Image(systemName: expandedID == item.id ? "chevron.up" : "chevron.down").font(.system(size: 18, weight: .semibold)).foregroundStyle(.black.opacity(0.7))
                }
            }.buttonStyle(.plain)

            if expandedID == item.id {
                // نص تحذيري داخلي
                if item.expiryText == "Set Date" {
                    Text("⚠️ Please set expiration date")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.red)
                        .padding(.bottom, 2)
                }

                HStack {
                    Text("Expiry Date").font(.system(size: 16)).italic()
                    Spacer()
                    HStack(spacing: 8) {
                        Text(item.expiryText).font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(item.expiryText == "Set Date" ? .red : (item.showAlertDot ? .red : .primary))
                        Button {
                            editingItemID = item.id
                            showDateEditor = true
                        } label: {
                            Image(systemName: "calendar.badge.plus")
                                .foregroundColor(Color(red: 0.0, green: 0.50, blue: 0.60))
                        }
                    }
                }
                HStack {
                    Text("Quantity").font(.system(size: 16)).italic()
                    Spacer()
                    HStack(spacing: 0) {
                        Button { changeQty(id: item.id, delta: -1) } label: { Text("–").font(.system(size: 20, weight: .bold)).frame(width: 44, height: 34).tint(.black) }
                        Text("\(item.quantity)").font(.system(size: 16, weight: .semibold)).frame(width: 44, height: 34)
                        Button { changeQty(id: item.id, delta: 1) } label: { Text("+").font(.system(size: 20, weight: .bold)).frame(width: 40, height: 30).tint(.black) }
                    }
                    .background(Capsule().fill(Color(red: 1.0, green: 0.89, blue: 0.745)))
                    .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color(red: 0.95, green: 0.65, blue: 0.30), lineWidth: 1))
                }
                
                Divider().padding(.vertical, 5)

                HStack(spacing: 15) {
                    if item.quantity == 0 || item.showAlertDot {
                        Button { restock(id: item.id) } label: {
                            HStack { Image(systemName: "arrow.uturn.backward.circle"); Text("Restock") }
                            .font(.system(size: 14, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(Color(red: 0.0, green: 0.50, blue: 0.60).opacity(0.1)).cornerRadius(10).foregroundColor(Color(red: 0.0, green: 0.50, blue: 0.60))
                        }
                    }
                    Button(role: .destructive) { deleteItem(id: item.id) } label: {
                        HStack { Image(systemName: "trash"); Text("Delete") }
                        .font(.system(size: 14, weight: .medium)).frame(maxWidth: .infinity)
                    }
                }
            }
        }.padding(.horizontal, 16).padding(.vertical, 18).frame(maxWidth: 340)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.86, green: 0.95, blue: 0.91)))
    }

    private func changeQty(id: UUID, delta: Int) {
            pantryStore.changeQty(id: id, delta: delta)
        }

        private func restock(id: UUID) {
            pantryStore.restock(id: id)
        }

        private func deleteItem(id: UUID) {
            withAnimation { pantryStore.delete(id: id) }
        }
        
        private func updateItemDate() {
            if let id = editingItemID {
                pantryStore.updateExpiry(id: id, date: tempDate)
            }
        }

    private func handleScannedBarcode(_ code: String) {
        guard !code.isEmpty else { return }
        isLoading = true
        let urlString = "https://world.openfoodfacts.org/api/v0/product/\(code).json"
        guard let url = URL(string: urlString) else { isLoading = false; return }
        
        URLSession.shared.dataTask(with: url) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let product = json["product"] as? [String: Any],
                   let productName = product["product_name"] as? String {
                    
                    let newItem = PantryItem(name: productName, quantity: 1, expiryText: "Set Date", showAlertDot: false)
                    withAnimation {
                        self.pantryStore.add(newItem)
                    }
                } else {
                    let newItem = PantryItem(name: "Item (\(code.suffix(4)))", quantity: 1, expiryText: "Set Date", showAlertDot: false)
                    withAnimation {
                        self.pantryStore.add(newItem)
                    }
                }
                self.scannedBarcode = ""
            }
        }.resume()
    }
}

struct ManualAddView: View {
    @EnvironmentObject private var pantryStore: PantryStore
    @State private var productName: String = ""
    @State private var quantity: String = ""
    @State private var expiryDate: Date? = nil
    @State private var showDatePicker: Bool = false
    @State private var nameError: Bool = false
    @State private var quantityError: Bool = false
    @State private var errorMessage: String? = nil
    @State private var showToast: Bool = false
    @State private var isSuccess: Bool = true
    @Environment(\.dismiss) private var dismiss

    private var formattedExpiryDate: String {
        guard let expiryDate else { return "" }
        let f = DateFormatter(); f.dateFormat = "dd MMM yyyy"; return f.string(from: expiryDate)
    }

    private var isFormFilled: Bool {
        !productName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !quantity.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        expiryDate != nil
    }

    var body: some View {
        ZStack {
            Color(red: 0.98, green: 0.96, blue: 0.92).ignoresSafeArea()
            VStack(spacing: 16) {
                HStack {
                    Button { dismiss() } label: {
                        HStack { Image(systemName: "chevron.left").bold().foregroundColor(.black); Text("Pantry").font(.system(size: 22)) }.foregroundColor(Color(red: 0.0, green: 0.50, blue: 0.60))
                    }.buttonStyle(.plain)
                    Spacer()
                    Text("Add Manually").font(.headline).foregroundStyle(Color(red: 0.0, green: 0.50, blue: 0.60)).padding(.trailing, 60)
                    Spacer()
                }.padding(.top, 8)

                VStack(spacing: 25) {
                    inputField(icon: "bag", placeholder: "Product Name", text: $productName, hasError: nameError)
                    inputField(icon: "basket", placeholder: "Quantity", text: $quantity, isNumber: true, hasError: quantityError)
                    
                    Button { withAnimation { showDatePicker.toggle() } } label: {
                        VStack(spacing: 6) {
                            HStack {
                                Image(systemName: "calendar").foregroundStyle(.secondary)
                                Text(formattedExpiryDate.isEmpty ? "Expiry Date" : formattedExpiryDate).foregroundStyle(formattedExpiryDate.isEmpty ? .tertiary : .primary).frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: showDatePicker ? "chevron.up" : "chevron.down").font(.system(size: 14, weight: .semibold))
                            }
                            Rectangle().fill(Color.black.opacity(0.2)).frame(height: 1)
                        }
                    }.buttonStyle(.plain)

                    if showDatePicker {
                        DatePicker("", selection: Binding(get: { expiryDate ?? Date() }, set: { expiryDate = $0 }), in: Date()..., displayedComponents: .date).datePickerStyle(.graphical).labelsHidden()
                    }
                }.padding(.top, 20)

                if let errorMessage { Text(errorMessage).foregroundColor(.red).font(.caption).bold().multilineTextAlignment(.center) }

                Button("Add Items") { validateAndAdd() }
                    .padding(.top, 8).frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Capsule().fill(isFormFilled ? Color.orange : Color.gray.opacity(0.4)))
                    .disabled(!isFormFilled)
                    .foregroundColor(.black).padding(.top, 20)

                Spacer()
            }.padding()
        }
        .navigationBarBackButtonHidden(true)
        .overlay(alignment: .top) {
            if showToast { ToastView(text: isSuccess ? "Item added successfully!" : "add failed try again", isSuccess: isSuccess).transition(.move(edge: .top)) }
        }
    }

    private func inputField(icon: String, placeholder: String, text: Binding<String>, isNumber: Bool = false, hasError: Bool = false) -> some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon).foregroundStyle(hasError ? .red : .secondary)
                TextField(placeholder, text: text).keyboardType(isNumber ? .numberPad : .default)
            }
            Rectangle().fill(hasError ? Color.red : Color.black.opacity(0.1)).frame(height: hasError ? 2 : 1)
        }
    }

    private func validateAndAdd() {
        nameError = false; quantityError = false
        let name = productName.trimmingCharacters(in: .whitespaces)
        let containsDigits = name.rangeOfCharacter(from: .decimalDigits) != nil
        let qtyInt = Int(quantity.trimmingCharacters(in: .whitespaces))
        
        if containsDigits {
            isSuccess = false
            errorMessage = "Product Name cannot contain numbers"
            nameError = true
            withAnimation { showToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { showToast = false } }
            return
        }

        if qtyInt == nil || qtyInt! <= 0 {
            isSuccess = false
            errorMessage = "Quantity must be numbers only"
            quantityError = true
            withAnimation { showToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { showToast = false } }
            return
        }

        pantryStore.add(PantryItem(name: name, quantity: qtyInt!, expiryText: formattedExpiryDate, showAlertDot: (expiryDate ?? Date()) < Date()))
        isSuccess = true; withAnimation { showToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { dismiss() }
    }
}

struct TabButton: View {
    let title: String; let tab: PantryTap; @Binding var selectedTab: PantryTap
    var body: some View {
        Button(action: { selectedTab = tab }) {
            Text(title).font(.system(size: 14, weight: .medium)).padding(.vertical, 10).frame(maxWidth: .infinity)
                .background(selectedTab == tab ? Color.orange : Color.white.opacity(0.6))
                .foregroundColor(selectedTab == tab ? .white : .black).cornerRadius(20).shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        }.buttonStyle(.plain)
    }
}

struct ToastView: View {
    let text: String; let isSuccess: Bool
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isSuccess ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(isSuccess ? .green : .red)
            Text(text).font(.subheadline).bold()
        }.padding().background(.ultraThinMaterial).clipShape(Capsule()).shadow(radius: 10).padding(.top, 10)
    }
}

struct BarcodeScannerView: UIViewControllerRepresentable {
    @Binding var scannedCode: String
    func makeUIViewController(context: Context) -> ScannerViewController {
        let controller = ScannerViewController(); controller.delegate = context.coordinator; return controller
    }
    func updateUIViewController(_ ui: ScannerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        var parent: BarcodeScannerView; init(_ p: BarcodeScannerView) { self.parent = p }
        func metadataOutput(_ o: AVCaptureMetadataOutput, didOutput m: [AVMetadataObject], from c: AVCaptureConnection) {
            if let obj = m.first as? AVMetadataMachineReadableCodeObject, let s = obj.stringValue {
                AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate)); parent.scannedCode = s
            }
        }
    }
}

class ScannerViewController: UIViewController {
    var captureSession: AVCaptureSession!; var previewLayer: AVCaptureVideoPreviewLayer!; var delegate: AVCaptureMetadataOutputObjectsDelegate?
    override func viewDidLoad() {
        super.viewDidLoad()
        captureSession = AVCaptureSession()
        guard let device = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: device) else { return }
        if captureSession.canAddInput(input) { captureSession.addInput(input) }
        let output = AVCaptureMetadataOutput()
        if captureSession.canAddOutput(output) {
            captureSession.addOutput(output); output.setMetadataObjectsDelegate(delegate, queue: .main)
            output.metadataObjectTypes = [.ean13, .qr, .ean8, .pdf417]
        }
        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession); previewLayer.frame = view.layer.bounds; previewLayer.videoGravity = .resizeAspectFill; view.layer.addSublayer(previewLayer)
        DispatchQueue.global(qos: .background).async { self.captureSession.startRunning() }
    }
}

