//
//  FilterMenu.swift
//  Stashh
//

import SwiftUI

/// A filter that takes any number of values. Its chip says the first one and how many more.
struct FilterMenu<Value: Hashable>: View {
    let title: LocalizedStringResource
    let symbol: FilterSymbol
    let options: [Value]
    @Binding var chosen: Set<Value>
    let name: (Value) -> String
    /// Where the name does not read aloud well, as "₺₺".
    var spokenName: ((Value) -> String)?

    private var summary: Text {
        let names = options.filter(chosen.contains).map(name)
        guard let first = names.first else { return Text(title) }
        return Text(verbatim: names.count > 1 ? "\(first) +\(names.count - 1)" : first)
    }

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { option in
                Toggle(isOn: $chosen[contains: option]) {
                    Text(name(option)).accessibilityLabel(spokenName?(option) ?? name(option))
                }
            }
            if !chosen.isEmpty {
                Divider()
                Button(.filterClear, systemImage: "xmark", action: clear)
            }
        } label: {
            FilterChipLabel(title: summary, symbol: symbol, isOn: !chosen.isEmpty)
        }
        .menuActionDismissBehavior(.disabled)
        .filterChip(isOn: !chosen.isEmpty)
    }

    private func clear() {
        chosen = []
    }
}
