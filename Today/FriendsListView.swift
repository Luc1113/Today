import SwiftUI

struct FriendsListView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var friendsService: FriendsService

    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.05, blue: 0.1),
                        Color(red: 0.1, green: 0.05, blue: 0.15)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        if friendsService.friends.isEmpty {
                            // Empty state
                            VStack(spacing: 16) {
                                Image(systemName: "person.2.slash")
                                    .font(.system(size: 60))
                                    .foregroundColor(.white.opacity(0.3))
                                    .padding(.top, 60)

                                Text("No Friends Yet")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)

                                Text("Add friends to see them here")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.6))
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                        } else {
                            // Friends list
                            LazyVStack(spacing: 12) {
                                ForEach(friendsService.friends) { friend in
                                    FriendRow(friend: friend, friendsService: friendsService)
                                }
                            }
                            .padding()
                        }

                        Spacer()
                            .frame(height: 100)
                    }
                }
            }
            .navigationTitle("Friends (\(friendsService.friends.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
        }
    }
}
