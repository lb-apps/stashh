//
//  AreaNameRepositoryProtocol.swift
//  Stashh
//



protocol AreaNameRepositoryProtocol: Sendable {
    /// What people call the part of the world around a point, or nothing when it has no name.
    func name(at coordinate: Coordinate) async -> String?
}
