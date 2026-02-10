import SwiftUI
import PhotosUI
import Combine

struct VisionBoardView: View {
    @StateObject private var viewModel = VisionBoardViewModel()
    @State private var selectedItems: [PhotosPickerItem] = []
    
    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]
    
    var body: some View {
        ZStack {
            if viewModel.photos.isEmpty {
                // Empty state
                VStack(spacing: 20) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 80))
                        .foregroundColor(.white.opacity(0.4))
                    
                    Text("Vision Board")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("Add photos you want to see for inspiration here")
                        .font(.body)
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                    
                    PhotosPicker(selection: $selectedItems, maxSelectionCount: 10, matching: .images) {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                            Text("Add Photos")
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(
                                colors: [Color.blue, Color.purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                        .shadow(color: Color.blue.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    .padding(.top, 8)
                }
            } else {
                // Photo grid
                VStack(spacing: 0) {
                    // Header with add button
                    HStack {
                        Text("Vision Board")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        PhotosPicker(selection: $selectedItems, maxSelectionCount: 10, matching: .images) {
                            Image(systemName: "plus.circle.fill")
                                .imageScale(.large)
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top)
                    .padding(.bottom, 8)
                    
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(viewModel.photos) { photo in
                                VisionBoardPhotoCell(photo: photo) {
                                    viewModel.deletePhoto(photo)
                                }
                            }
                        }
                        .padding()
                        .padding(.bottom, 100)
                    }
                }
            }
        }
        .onChange(of: selectedItems) { oldValue, newValue in
            Task {
                await viewModel.loadPhotos(from: newValue)
                selectedItems = []
            }
        }
    }
}

// MARK: - Photo Cell

struct VisionBoardPhotoCell: View {
    let photo: VisionBoardPhoto
    let onDelete: () -> Void
    @State private var showDeleteConfirmation = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                // Photo
                if let image = photo.image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geometry.size.width, height: geometry.size.width)
                        .clipped()
                        .cornerRadius(12)
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.1))
                        .frame(width: geometry.size.width, height: geometry.size.width)
                }
                
                // Delete button
                Button {
                    showDeleteConfirmation = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundColor(.white)
                        .background(
                            Circle()
                                .fill(Color.black.opacity(0.6))
                                .frame(width: 28, height: 28)
                        )
                }
                .padding(8)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .alert("Delete this photo?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                onDelete()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - View Model

class VisionBoardViewModel: ObservableObject {
    @Published var photos: [VisionBoardPhoto] = []
    
    private let saveKey = "visionBoardPhotos"
    
    init() {
        loadSavedPhotos()
    }
    
    @MainActor
    func loadPhotos(from items: [PhotosPickerItem]) async {
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                continue
            }
            
            // Compress image to reasonable size
            let maxDimension: CGFloat = 1024
            let resizedImage = resizeImage(image: image, maxDimension: maxDimension)
            
            guard let compressedData = resizedImage.jpegData(compressionQuality: 0.8) else {
                continue
            }
            
            let photo = VisionBoardPhoto(
                id: UUID().uuidString,
                image: resizedImage,
                imageData: compressedData
            )
            
            photos.append(photo)
        }
        
        savePhotos()
    }
    
    func deletePhoto(_ photo: VisionBoardPhoto) {
        photos.removeAll { $0.id == photo.id }
        savePhotos()
    }
    
    private func resizeImage(image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let ratio = min(maxDimension / size.width, maxDimension / size.height)
        
        if ratio >= 1 {
            return image
        }
        
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return newImage ?? image
    }
    
    private func savePhotos() {
        let encoder = JSONEncoder()
        let photosToSave = photos.map { photo -> SavedPhoto in
            SavedPhoto(id: photo.id, imageData: photo.imageData ?? Data())
        }
        
        if let encoded = try? encoder.encode(photosToSave) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func loadSavedPhotos() {
        guard let data = UserDefaults.standard.data(forKey: saveKey) else {
            return
        }
        
        let decoder = JSONDecoder()
        guard let savedPhotos = try? decoder.decode([SavedPhoto].self, from: data) else {
            return
        }
        
        photos = savedPhotos.compactMap { saved in
            guard let image = UIImage(data: saved.imageData) else {
                return nil
            }
            return VisionBoardPhoto(id: saved.id, image: image, imageData: saved.imageData)
        }
    }
}

// MARK: - Models

struct VisionBoardPhoto: Identifiable {
    let id: String
    let image: UIImage?
    let imageData: Data?
}

struct SavedPhoto: Codable {
    let id: String
    let imageData: Data
}
