import SwiftUI

struct RewardsView: View {
    @EnvironmentObject var store: BePresentStore
    @State private var selectedSegment = 0
    @State private var alertMessage = ""
    @State private var showAlert = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack {
                    Label("\(store.presentPoints) Present Points", systemImage: "sparkles")
                        .font(.headline)
                        .foregroundStyle(.indigo)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 8)

                Picker("Section", selection: $selectedSegment) {
                    Text("Quests").tag(0)
                    Text("Rewards").tag(1)
                    Text("Badges").tag(2)
                }
                .pickerStyle(.segmented)
                .padding()

                if selectedSegment == 0 {
                    questsList
                } else if selectedSegment == 1 {
                    rewardsList
                } else {
                    badgesGrid
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Quests & Rewards")
            .alert("Reward", isPresented: $showAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
    }

    private var questsList: some View {
        List {
            ForEach(store.quests) { quest in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: quest.icon)
                            .foregroundStyle(.orange)
                        VStack(alignment: .leading) {
                            Text(quest.title)
                                .font(.headline)
                            Text(quest.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("+\(quest.rewardPoints) pts")
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                    }

                    ProgressView(value: quest.progress)
                        .tint(.indigo)

                    HStack {
                        Text("\(min(quest.currentValue, quest.targetValue)) / \(quest.targetValue)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Spacer()
                        if quest.isClaimed {
                            Text("Claimed")
                                .font(.caption.bold())
                                .foregroundStyle(.green)
                        } else if quest.isCompleted {
                            Button("Claim") {
                                store.claimQuest(quest)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .tint(.indigo)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var rewardsList: some View {
        List {
            Section("Real-Life Perks") {
                ForEach(store.rewardsCatalog) { item in
                    HStack(spacing: 14) {
                        Image(systemName: item.icon)
                            .font(.title2)
                            .foregroundStyle(.indigo)
                            .frame(width: 44, height: 44)
                            .background(Color.indigo.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.headline)
                            Text("\(item.partner) • \(item.description)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button {
                            if store.redeemReward(item) {
                                alertMessage = "Redeemed \(item.title)! Check your vouchers below."
                            } else {
                                alertMessage = "Not enough Present Points. Complete more sessions!"
                            }
                            showAlert = true
                        } label: {
                            Text("\(item.costPoints)")
                                .font(.caption.bold())
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)
                    }
                    .padding(.vertical, 4)
                }
            }

            if !store.redeemedRewards.isEmpty {
                Section("My Vouchers") {
                    ForEach(store.redeemedRewards) { voucher in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(voucher.rewardTitle)
                                .font(.headline)
                            Text("Code: \(voucher.code)")
                                .font(.subheadline.monospaced().bold())
                                .foregroundStyle(.indigo)
                        }
                    }
                }
            }
        }
    }

    private var badgesGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(store.badges) { badge in
                    VStack(spacing: 10) {
                        Image(systemName: badge.icon)
                            .font(.system(size: 32))
                            .foregroundStyle(badge.isUnlocked ? .orange : .gray)
                        Text(badge.title)
                            .font(.headline)
                        Text(badge.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .opacity(badge.isUnlocked ? 1.0 : 0.55)
                }
            }
            .padding()
        }
    }
}
