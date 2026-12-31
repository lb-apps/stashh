//
//  SignInTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

private let code = "AbCdEfGhIjKlMnOpQrStUvWxYz012-_9"

@Suite("DM link")
struct SignInLinkTests {
    @Test("Is found on its own and inside a message", arguments: [
        "https://stashh.me/app/a/\(code)",
        "https://stashh.me/app/a/\(code)?next=premium",
        "Haritan hazır: https://stashh.me/app/a/\(code) 🗺️",
        "stashh.me/app/a/\(code).",
        "https://l.instagram.com/?u=https%3A%2F%2Fstashh.me%2Fapp%2Fa%2F\(code)&e=AT0x-y",
        "https://l.instagram.com/?u=https%3A%2F%2Fstashh.me%2Fapp%2Fa%2F\(code)%3Fnext%3Dpremium&e=AT0x-y",
    ])
    func found(_ text: String) {
        #expect(SignInLink(in: text)?.code == code)
    }

    @Test("Says when it leads to Premium")
    func premium() {
        #expect(SignInLink(in: "https://stashh.me/app/a/\(code)?next=premium")?.opensPremium == true)
        #expect(SignInLink(in: "https://stashh.me/app/a/\(code)?next=other")?.opensPremium == false)
        #expect(SignInLink(in: "https://stashh.me/app/a/\(code)")?.opensPremium == false)
    }

    @Test("Anything else is not one", arguments: [
        "", "harita", "https://stashh.me/app", "https://stashh.me/app/a/short",
        "https://stashh.me/app/a/\(code)X", "https://example.com/a/\(code)",
        "https://www.instagram.com/reel/\(code)",
    ])
    func notFound(_ text: String) {
        #expect(SignInLink(in: text) == nil)
    }
}

@Suite("Handoff from Instagram's browser")
struct SignInHandoffTests {
    private let scheme = "io.littlebigapps.stashh"
    private let token = String(repeating: "a1", count: 28)

    @Test("Carries the token, and says when it leads to Premium")
    func read() throws {
        let plain = try #require(URL(string: "\(scheme)://sign-in?token_hash=\(token)"))
        #expect(SignInHandoff(url: plain, scheme: scheme)?.tokenHash == token)
        #expect(SignInHandoff(url: plain, scheme: scheme)?.opensPremium == false)
        let premium = try #require(URL(string: "\(scheme)://sign-in?token_hash=\(token)&next=premium"))
        #expect(SignInHandoff(url: premium, scheme: scheme)?.opensPremium == true)
    }

    @Test("Anything else is not one", arguments: [
        "io.littlebigapps.stashh://open", "io.littlebigapps.stashh://sign-in",
        "io.littlebigapps.stashh://sign-in?token_hash=short", "io.littlebigapps.stashh://sign-in?token_hash=../../../../../../etc",
        "https://stashh.me/sign-in?token_hash=a1a1a1a1a1a1a1a1a1a1", "stashh://sign-in?token_hash=a1a1a1a1a1a1a1a1a1a1",
    ])
    func rejected(_ text: String) throws {
        #expect(SignInHandoff(url: try #require(URL(string: text)), scheme: scheme) == nil)
    }
}

@MainActor
@Suite("Signing in with a link")
struct SignInModelTests {
    private let analytics = RecordingAnalytics()

    private final class Repository: SignInRepositoryProtocol, @unchecked Sendable {
        var error: APIError?
        private(set) var codes: [String] = []

        func redeem(_ link: SignInLink) async throws(APIError) -> SignInToken {
            codes.append(link.code)
            if let error { throw error }
            return SignInToken(tokenHash: "hash")
        }
    }

    private actor Sessions {
        private(set) var hashes: [String] = []
        func start(_ hash: String) { hashes.append(hash) }
    }

    @Test("A pasted message becomes a session")
    func signsIn() async {
        let repository = Repository(), sessions = Sessions()
        let model = SignInModel(repository: repository, analytics: analytics) { await sessions.start($0); return "me" }
        await model.paste("Your map: https://stashh.me/app/a/\(code)")
        #expect(repository.codes == [code])
        #expect(await sessions.hashes == ["hash"])
        #expect(model.failure == nil)
        #expect(!model.isSigningIn)
        #expect(analytics.calls == [.identify("me"), .track(.mapLinkOpened)])
    }

    @Test("A handoff becomes a session without redeeming anything")
    func handoff() async throws {
        let repository = Repository(), sessions = Sessions()
        let model = SignInModel(repository: repository, analytics: analytics) { await sessions.start($0); return "me" }
        let token = String(repeating: "b2", count: 28)
        let url = try #require(URL(string: "app.id://sign-in?token_hash=\(token)&next=premium"))
        var premium: Bool?
        model.didSignIn = { _, opensPremium in premium = opensPremium }
        await model.signIn(with: try #require(SignInHandoff(url: url, scheme: "app.id")))
        #expect(repository.codes.isEmpty)
        #expect(await sessions.hashes == [token])
        #expect(premium == true)
        #expect(analytics.calls == [.identify("me"), .track(.mapLinkOpened)])
    }

    @Test("Text without a link asks nobody")
    func notALink() async {
        let repository = Repository()
        let model = SignInModel(repository: repository, analytics: analytics) { _ in "me" }
        await model.paste("hello")
        #expect(model.failure == .notALink)
        #expect(repository.codes.isEmpty)
        #expect(analytics.calls.isEmpty)
    }

    @Test("Each failure is told apart, and the next try clears it")
    func failures() async {
        let repository = Repository()
        let model = SignInModel(repository: repository, analytics: analytics) { _ in "me" }
        let link = "https://stashh.me/app/a/\(code)"
        for (error, failure) in [
            (APIError.signInLinkInvalid, SignInModel.Failure.invalidLink),
            (.networkError(underlying: URLError(.notConnectedToInternet)), .offline),
            (.rateLimited, .other),
        ] {
            repository.error = error
            await model.paste(link)
            #expect(model.failure == failure)
        }
        repository.error = nil
        await model.paste(link)
        #expect(model.failure == nil)
    }

    @Test("A session that cannot start is a failure too")
    func sessionFails() async {
        let model = SignInModel(repository: Repository(), analytics: analytics) { _ in throw URLError(.timedOut) }
        await model.paste("https://stashh.me/app/a/\(code)")
        #expect(model.failure == .offline)
        #expect(analytics.calls == [.track(.mapLinkFailed)])
    }
}
