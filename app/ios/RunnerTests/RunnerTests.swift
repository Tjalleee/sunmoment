import Flutter
import UIKit
import XCTest

@testable import Runner

/// The household sync's cryptography on iOS (AppDelegate.swift,
/// `SyncCrypto`: Apple CryptoKit) against fixed vectors.
///
/// The same vectors are checked against the Dart side (Android) in
/// app/test/sync_crypto_test.dart, which also checks that this file holds
/// the same bytes. They were made with a third implementation (OpenSSL).
/// Same bytes on both sides: an iPhone and an Android phone in one
/// household read each other's blocks.
class RunnerTests: XCTestCase {
  let key = "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  let nonce = "a0a1a2a3a4a5a6a7a8a9aaab"
  let aad = "sunmoment-sync-v1|00112233445566778899aabbccddeeff|ffeeddccbbaa99887766554433221100"
  let plain =
    "7b2276223a312c226174223a313739343532383030303030302c2272"
    + "756e73223a5b22323032362d31312d31337c7761736d616368696e65225d2c226e6161"
    + "6d223a225a6fc3ab20e29880227d"
  let sealed =
    "a0a1a2a3a4a5a6a7a8a9aaab9d3a0a0f7ffa2e9d0311a5e9364df9ea459e"
    + "6120a287725cac2204f40ac50623e82d65cd9f1065106ead29f93a06f4983476272b0a"
    + "b9741b6303277cca11e4dd9686a7355f664fc0167a7f3af2e95acb886186298214030c"
    + "f42089b402"
  let sealedEmpty = "a0a1a2a3a4a5a6a7a8a9aaab5c699625af4b93a0f8220a2a6119c5d0"
  let writeMessage =
    "sunmoment-write-v1|00112233445566778899aabbccddeeff|ffeeddccbbaa99887766554433221100"
  let hmac = "9ace8dc8beddab6ecdd382bfc7bc321487dff6897a6e91ac8e88ab1a12af924c"
  let sha = "2d76fa306caf64b19126e58334fc1d082da0386d5874a58f7abdd5f9892e1ddc"
  // SAFE-PAIR: P-256 ECDH (OpenSSL), also in OsCryptoTest.kt.
  let ecdhPrivA = "c88f01f510d9ac3f70a292daa2316de544e9aab8afe84049c62a9c57862d1433"
  let ecdhPubA =
    "04dad0b65394221cf9b051e1feca5787d098dfe637fc90b9ef945d0c3772581180"
    + "5271a0461cdb8252d61f1c456fa3e59ab1f45b33accf5f58389e0577b8990bb3"
  let ecdhPrivB = "0a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20212223242526272829"
  let ecdhPubB =
    "0424ac923b7211ddd1da58d1a1bac605dc9060b4da5542c8432f1bd42c45953271"
    + "6a81b1e71d07038e36f4100fb1d7bc5a0e5df22cbb25cc98c0791c04d3c5ac86"
  let ecdhShared = "2ad26671ca5433abe013c2af1ef52c4362a8ba3b47c697b08804b3608c52e6b9"

  func unhex(_ s: String) -> Data {
    var out = Data()
    var i = s.startIndex
    while i < s.endIndex {
      let j = s.index(i, offsetBy: 2)
      out.append(UInt8(s[i..<j], radix: 16)!)
      i = j
    }
    return out
  }

  func hex(_ d: Data) -> String {
    d.map { String(format: "%02x", $0) }.joined()
  }

  func testSealGivesTheSameBytesAsAndroid() {
    let out = SyncCrypto.seal(
      key: unhex(key), nonce: unhex(nonce), plaintext: unhex(plain), aad: Data(aad.utf8))
    XCTAssertEqual(out.map(hex), sealed)
    let empty = SyncCrypto.seal(
      key: unhex(key), nonce: unhex(nonce), plaintext: Data(), aad: Data())
    XCTAssertEqual(empty.map(hex), sealedEmpty)
  }

  func testOpenReadsABlockFromAndroid() {
    let clear = SyncCrypto.open(key: unhex(key), sealed: unhex(sealed), aad: Data(aad.utf8))
    XCTAssertEqual(clear.map(hex), plain)
    XCTAssertEqual(
      SyncCrypto.open(key: unhex(key), sealed: unhex(sealedEmpty), aad: Data()), Data())
  }

  func testOpenRefusesWhatIsNotAuthentic() {
    var otherKey = unhex(key)
    otherKey[0] ^= 1
    XCTAssertNil(SyncCrypto.open(key: otherKey, sealed: unhex(sealed), aad: Data(aad.utf8)))
    XCTAssertNil(
      SyncCrypto.open(key: unhex(key), sealed: unhex(sealed), aad: Data((aad + "!").utf8)))
    for at in [0, 12, unhex(sealed).count - 1] {
      var changed = unhex(sealed)
      changed[at] ^= 0x80
      XCTAssertNil(SyncCrypto.open(key: unhex(key), sealed: changed, aad: Data(aad.utf8)))
    }
    XCTAssertNil(
      SyncCrypto.open(key: unhex(key), sealed: unhex(sealed).prefix(27), aad: Data(aad.utf8)))
    XCTAssertNil(
      SyncCrypto.open(key: unhex(key).prefix(16), sealed: unhex(sealed), aad: Data(aad.utf8)))
  }

  func testSealWithoutNonceMakesANewOneEachTime() {
    let a = SyncCrypto.seal(key: unhex(key), nonce: nil, plaintext: unhex(plain), aad: Data())
    let b = SyncCrypto.seal(key: unhex(key), nonce: nil, plaintext: unhex(plain), aad: Data())
    XCTAssertNotNil(a)
    XCTAssertEqual(a?.count, 12 + unhex(plain).count + 16)
    XCTAssertNotEqual(a?.prefix(12), b?.prefix(12))
    XCTAssertEqual(a.flatMap { SyncCrypto.open(key: unhex(key), sealed: $0, aad: Data()) }, unhex(plain))
    // A key or nonce of the wrong length: no answer.
    XCTAssertNil(
      SyncCrypto.seal(key: unhex(key).prefix(16), nonce: nil, plaintext: Data(), aad: Data()))
    XCTAssertNil(
      SyncCrypto.seal(key: unhex(key), nonce: unhex(nonce).prefix(8), plaintext: Data(), aad: Data()))
  }

  func testHmacAndSha() {
    XCTAssertEqual(
      hex(SyncCrypto.hmacSha256(key: unhex(key), data: Data(writeMessage.utf8))), hmac)
    XCTAssertEqual(hex(SyncCrypto.sha256(unhex(plain))), sha)
  }

  /// SAFE-PAIR: the same secret as Android and the Dart side.
  func testEcdhP256() {
    XCTAssertEqual(
      SyncCrypto.ecdh(privateKey: unhex(ecdhPrivA), peerPublicKey: unhex(ecdhPubB)).map(hex),
      ecdhShared)
    XCTAssertEqual(
      SyncCrypto.ecdh(privateKey: unhex(ecdhPrivB), peerPublicKey: unhex(ecdhPubA)).map(hex),
      ecdhShared)
    var bad = unhex(ecdhPubB)
    bad[64] ^= 1
    XCTAssertNil(SyncCrypto.ecdh(privateKey: unhex(ecdhPrivA), peerPublicKey: bad))
    let (priv, pub) = SyncCrypto.ecdhKeyPair()
    XCTAssertEqual(priv.count, 32)
    XCTAssertEqual(pub.count, 65)
    XCTAssertEqual(
      SyncCrypto.ecdh(privateKey: priv, peerPublicKey: unhex(ecdhPubA)),
      SyncCrypto.ecdh(privateKey: unhex(ecdhPrivA), peerPublicKey: pub))
  }

  /// The widget's link opens a day, and nothing else: any app can open it.
  func testWidgetLinkOnlyChoosesADay() {
    func action(_ s: String) -> String? { SunMomentPlugin.dayAction(URL(string: s)!) }
    XCTAssertEqual(action("sunmoment://morgen"), "morgen")
    XCTAssertEqual(action("sunmoment://vandaag"), "vandaag")
    XCTAssertEqual(action("sunmoment://beste"), "beste")
    XCTAssertNil(action("sunmoment://open"))
    XCTAssertNil(action("sunmoment://delen"))
    XCTAssertNil(action("sunmoment://aan%7C2026-12-25%7Cwasmachine"))
    XCTAssertNil(action("https://morgen"))
  }

  func testRandom() {
    let a = SyncCrypto.random(64)
    XCTAssertEqual(a?.count, 64)
    XCTAssertNotEqual(a, SyncCrypto.random(64))
    XCTAssertNil(SyncCrypto.random(0))
  }

  /// Review R1: the same redirect rule as OsHttpTest.kt on Android.
  func testRedirectOnlyToTheSameOrigin() {
    let from = URL(string: "https://sync.example.org/v1/abc")!
    func may(_ to: String, method: String = "GET", follow: Bool = true, hops: Int = 0) -> Bool {
      OsHttp.mayFollow(
        from: from, to: URL(string: to)!, method: method, follow: follow, hops: hops,
        maxRedirects: 5)
    }
    XCTAssertTrue(may("https://sync.example.org/v2/abc"))
    XCTAssertTrue(may("https://SYNC.example.org:443/x"))
    XCTAssertFalse(may("https://evil.example.net/v1/abc"))
    XCTAssertFalse(may("http://sync.example.org/v1/abc"))
    XCTAssertFalse(may("https://sync.example.org:8443/v1/abc"))
    XCTAssertFalse(may("https://sync.example.org/v2/abc", method: "PUT"))
    XCTAssertFalse(may("https://sync.example.org/v2/abc", method: "DELETE"))
    XCTAssertFalse(may("https://sync.example.org/v2/abc", follow: false))
    XCTAssertFalse(may("https://sync.example.org/v2/abc", hops: 5))
  }
}
