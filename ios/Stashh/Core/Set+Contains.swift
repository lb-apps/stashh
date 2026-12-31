//
//  Set+Contains.swift
//  Stashh
//

extension Set {
    /// Whether the element is in the set, as something a toggle can be bound to.
    subscript(contains element: Element) -> Bool {
        get { contains(element) }
        set {
            if newValue { insert(element) } else { remove(element) }
        }
    }
}
