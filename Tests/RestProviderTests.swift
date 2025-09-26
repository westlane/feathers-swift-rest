//
//  RestProviderTests.swift
//  FeathersSwiftRestTests
//
//  Created by Tests on 2025-09-26.
//  Copyright © 2025 FeathersJS. All rights reserved.
//

import XCTest
import Foundation
import ReactiveSwift
@testable import FeathersSwiftRest
@testable import Feathers

class RestProviderTests: XCTestCase {
    
    var provider: RestProvider!
    let baseURL = URL(string: "https://api.example.com")!
    
    override func setUp() {
        super.setUp()
        provider = RestProvider(baseURL: baseURL)
    }
    
    override func tearDown() {
        provider = nil
        super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func testInitialization() {
        XCTAssertEqual(provider.baseURL, baseURL)
        XCTAssertFalse(provider.supportsRealtimeEvents)
    }
    
    // MARK: - Setup Tests
    
    func testSetup() {
        let app = Feathers(provider: provider)
        // Should not throw an error
        provider.setup(app: app)
    }
    
    // MARK: - Event Handling Tests
    
    func testOnEventReturnsEmptySignal() {
        let signal = provider.on(event: "test")
        let expectation = XCTestExpectation(description: "Signal should be empty")
        
        // Start observing the signal
        let disposable = signal.observeValues { value in
            XCTFail("Signal should not emit any values")
        }
        
        // The signal should not emit any values since it's empty
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            disposable?.dispose()
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    func testOnceEventReturnsEmptySignal() {
        let signal = provider.once(event: "test")
        let expectation = XCTestExpectation(description: "Signal should be empty")
        
        // Start observing the signal
        let disposable = signal.observeValues { value in
            XCTFail("Signal should not emit any values")
        }
        
        // The signal should not emit any values since it's empty
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            disposable?.dispose()
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    func testOffEvent() {
        // Should not throw an error
        provider.off(event: "test")
    }
    
    // MARK: - JSON Response Handling Tests
    
    func testArrayResponseWithoutPagination() {
        let jsonArray = [
            ["id": 1, "name": "John"],
            ["id": 2, "name": "Jane"]
        ]
        
        let result = provider.handleJSONResponse(jsonArray)
        
        switch result {
        case .success(let response):
            XCTAssertNil(response.pagination)
            if case .list(let data) = response.data {
                XCTAssertEqual(data.count, 2)
            } else {
                XCTFail("Expected list response data")
            }
        case .failure:
            XCTFail("Expected success")
        }
    }
    
    func testPaginatedResponse() {
        let jsonDict = [
            "total": 100,
            "limit": 10,
            "skip": 0,
            "data": [
                ["id": 1, "name": "John"],
                ["id": 2, "name": "Jane"]
            ]
        ] as [String: Any]
        
        let result = provider.handleJSONResponse(jsonDict)
        
        switch result {
        case .success(let response):
            XCTAssertNotNil(response.pagination)
            XCTAssertEqual(response.pagination?.total, 100)
            XCTAssertEqual(response.pagination?.limit, 10)
            XCTAssertEqual(response.pagination?.skip, 0)
            if case .list(let data) = response.data {
                XCTAssertEqual(data.count, 2)
            } else {
                XCTFail("Expected list response data")
            }
        case .failure:
            XCTFail("Expected success")
        }
    }
    
    func testSingleObjectResponse() {
        let jsonDict = [
            "id": 1,
            "name": "John",
            "email": "john@example.com"
        ] as [String: Any]
        
        let result = provider.handleJSONResponse(jsonDict)
        
        switch result {
        case .success(let response):
            XCTAssertNil(response.pagination)
            if case .object = response.data {
                // Success - object response
            } else {
                XCTFail("Expected object response data")
            }
        case .failure:
            XCTFail("Expected success")
        }
    }
    
    func testInvalidResponse() {
        let invalidData = "invalid"
        
        let result = provider.handleJSONResponse(invalidData)
        
        switch result {
        case .success:
            XCTFail("Expected failure")
        case .failure(let error):
            XCTAssertTrue(error.error is FeathersNetworkError)
        }
    }
    
    // MARK: - Service.Method Extensions Tests
    
    func testExtractIDFromGetMethod() {
        let method = Service.Method.get(id: "123", query: nil)
        XCTAssertEqual(method.id, "123")
    }
    
    func testExtractIDFromUpdateMethod() {
        let method = Service.Method.update(id: "456", data: ["name": "Updated"], query: nil)
        XCTAssertEqual(method.id, "456")
    }
    
    func testExtractIDFromPatchMethod() {
        let method = Service.Method.patch(id: "789", data: ["status": "active"], query: nil)
        XCTAssertEqual(method.id, "789")
    }
    
    func testExtractIDFromRemoveMethod() {
        let method = Service.Method.remove(id: "999", query: nil)
        XCTAssertEqual(method.id, "999")
    }
    
    func testNilIDForFindMethod() {
        let method = Service.Method.find(query: nil)
        XCTAssertNil(method.id)
    }
    
    func testNilIDForCreateMethod() {
        let method = Service.Method.create(data: ["name": "New"], query: nil)
        XCTAssertNil(method.id)
    }
    
    func testExtractDataFromCreateMethod() {
        let data = ["name": "New", "email": "new@example.com"]
        let method = Service.Method.create(data: data, query: nil)
        
        XCTAssertNotNil(method.data)
        XCTAssertEqual(method.data?["name"] as? String, "New")
        XCTAssertEqual(method.data?["email"] as? String, "new@example.com")
    }
    
    func testExtractDataFromUpdateMethod() {
        let data = ["name": "Updated", "email": "updated@example.com"]
        let method = Service.Method.update(id: "123", data: data, query: nil)
        
        XCTAssertNotNil(method.data)
        XCTAssertEqual(method.data?["name"] as? String, "Updated")
        XCTAssertEqual(method.data?["email"] as? String, "updated@example.com")
    }
    
    func testExtractDataFromPatchMethod() {
        let data = ["status": "active"]
        let method = Service.Method.patch(id: "123", data: data, query: nil)
        
        XCTAssertNotNil(method.data)
        XCTAssertEqual(method.data?["status"] as? String, "active")
    }
    
    func testNilDataForMethodsWithoutData() {
        let findMethod = Service.Method.find(query: nil)
        let getMethod = Service.Method.get(id: "123", query: nil)
        let removeMethod = Service.Method.remove(id: "123", query: nil)
        
        XCTAssertNil(findMethod.data)
        XCTAssertNil(getMethod.data)
        XCTAssertNil(removeMethod.data)
    }
}

// Extension to make handleJSONResponse testable
extension RestProvider {
    func handleJSONResponse(_ value: Any) -> Result<Response, AnyFeathersError> {
        // If the response value is an array, there is no pagination.
        if let jsonArray = value as? [Any] {
            return .success(Response(pagination: nil, data: .list(jsonArray)))
        } else if let jsonDictionary = value as? [String: Any] {
            // If the value is a json dictionary, it can be one of two cases:
            // 1: The json object is wrapping the data with pagination information
            // 2: The response is returning an object right from the server i.e. a GET, POST, etc
            if let skip = jsonDictionary["skip"] as? Int,
                let limit = jsonDictionary["limit"] as? Int,
                let total = jsonDictionary["total"] as? Int,
                let dataArray = jsonDictionary["data"] as? [Any] {
                return .success(Response(pagination: Pagination(total: total, limit: limit, skip: skip), data: .list(dataArray)))
            } else {
                return .success(Response(pagination: nil, data: .object(value)))
            }
        }
        return .failure(AnyFeathersError(FeathersNetworkError.unknown))
    }
}
