import SwiftUI

struct FriendFeedCard: View {
    let feedItem: FeedItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header: name + rating badge
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(feedItem.effectiveDisplayName)
                        .font(.headline)
                        .foregroundColor(.white)

                    Text("@\(feedItem.username)")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))

                    Text(timeAgoString(from: feedItem.lastUpdated))
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.5))
                }

                Spacer()

                // Today's rating badge
                if let rating = feedItem.rating {
                    VStack(spacing: 4) {
                        Text(ratingEmoji(rating))
                            .font(.title2)

                        Text(ratingLabel(rating))
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(colorForRating(rating).opacity(0.8))
                    .cornerRadius(16)
                }
            }

            // Week graph
            if !feedItem.weekRatings.isEmpty {
                WeekProgressBar(ratings: feedItem.weekRatings)
                    .frame(height: 32)
            }

            // Status message
            if let status = feedItem.statusMessage, !status.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "quote.bubble.fill")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))

                    Text(status)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(3)

                    Spacer()
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
    }

    // MARK: - Helper Functions
    private func ratingLabel(_ rating: Int) -> String {
        switch rating {
        case 0: return "Awful"
        case 1: return "Bad"
        case 2: return "Meh"
        case 3: return "Okay"
        case 4: return "Good"
        case 5: return "Great"
        case 6: return "Amazing"
        default: return "Unknown"
        }
    }

    private func ratingEmoji(_ rating: Int) -> String {
        switch rating {
        case 0: return "😞"
        case 1: return "😕"
        case 2: return "😐"
        case 3: return "🙂"
        case 4: return "😊"
        case 5: return "😄"
        case 6: return "🤩"
        default: return "❓"
        }
    }

    private func timeAgoString(from date: Date) -> String {
        let seconds = Int(Date().timeIntervalSince(date))

        if seconds < 60 {
            return "Just now"
        } else if seconds < 3600 {
            let minutes = seconds / 60
            return "\(minutes)m ago"
        } else if seconds < 86400 {
            let hours = seconds / 3600
            return "\(hours)h ago"
        } else {
            let days = seconds / 86400
            return "\(days)d ago"
        }
    }
}
