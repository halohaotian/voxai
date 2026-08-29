import XCTest
@testable import VoxAI

/// 测试 KeychainStore — save / read / delete / replace。
final class KeychainStoreTests: XCTestCase {

    /// 测试 save + read 往返。
    func testSaveAndRead() async throws {
        let store = KeychainStore()
        let providerID = UUID()
        let secret = "sk-test-key-\(UUID().uuidString.prefix(8))"
        let ref = "test-apikey-\(providerID.uuidString)"

        // 先清理可能残留的 key
        try? await store.delete(ref: ref)

        // 使用 save 方法
        // KeychainStore.save 签名是 save(_:for:) -> ref = "apikey-\(providerID)"
        // 但为了测试，我们直接用 providerID
        let savedRef = try await store.save(secret, for: providerID)
        XCTAssertEqual(savedRef, "apikey-\(providerID.uuidString)")

        let readValue = try await store.read(ref: savedRef)
        XCTAssertEqual(readValue, secret, "读取的值应与保存的值一致")

        // 清理
        try await store.delete(ref: savedRef)
    }

    /// 测试 delete 后 read throws。
    func testDeleteThenReadThrows() async throws {
        let store = KeychainStore()
        let providerID = UUID()
        let secret = "sk-delete-test"
        let ref = try await store.save(secret, for: providerID)

        // 验证能读到
        let readValue = try await store.read(ref: ref)
        XCTAssertEqual(readValue, secret)

        // 删除
        try await store.delete(ref: ref)

        // 再读应抛出 apiKeyMissing
        do {
            _ = try await store.read(ref: ref)
            XCTFail("删除后读取应抛出错误")
        } catch let error as VoxAIError {
            if case .apiKeyMissing = error {
                // 预期行为
            } else {
                XCTFail("应抛出 apiKeyMissing，实际：\(error)")
            }
        }
    }

    /// 测试 replace。
    func testReplace() async throws {
        let store = KeychainStore()
        let providerID = UUID()
        let originalSecret = "sk-original-\(UUID().uuidString.prefix(8))"
        let newSecret = "sk-replaced-\(UUID().uuidString.prefix(8))"

        let ref = try await store.save(originalSecret, for: providerID)

        // 替换
        try await store.replace(newSecret, ref: ref)

        // 验证新值
        let readValue = try await store.read(ref: ref)
        XCTAssertEqual(readValue, newSecret, "替换后应返回新值")

        // 清理
        try await store.delete(ref: ref)
    }

    /// 测试 save 幂等性（同一 providerID 再次 save 会更新）。
    func testSaveIdempotent() async throws {
        let store = KeychainStore()
        let providerID = UUID()
        let secret1 = "sk-first"
        let secret2 = "sk-second"

        let ref1 = try await store.save(secret1, for: providerID)
        let ref2 = try await store.save(secret2, for: providerID)

        XCTAssertEqual(ref1, ref2, "同一 providerID 的 ref 应一致")

        let readValue = try await store.read(ref: ref1)
        XCTAssertEqual(readValue, secret2, "第二次 save 应覆盖第一次的值")

        // 清理
        try await store.delete(ref: ref1)
    }

    /// 测试 read 不存在的 ref。
    func testReadNonExistentThrows() async throws {
        let store = KeychainStore()
        let fakeRef = "apikey-nonexistent-\(UUID().uuidString)"

        do {
            _ = try await store.read(ref: fakeRef)
            XCTFail("读取不存在的 ref 应抛出错误")
        } catch let error as VoxAIError {
            if case .apiKeyMissing = error {
                // 预期行为
            } else {
                // 其他 Keychain 错误也可接受
            }
        }
    }
}
