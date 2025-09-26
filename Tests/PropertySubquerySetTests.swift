//
//  PropertySubquerySetTests.swift
//  FeathersSwiftRestTests
//
//  Created by Tests on 2025-09-26.
//  Copyright © 2025 FeathersJS. All rights reserved.
//

import XCTest
import Foundation
@testable import FeathersSwiftRest

class PropertySubquerySetTests: XCTestCase {
    
    // MARK: - Type Detection Tests
    
    func testArrayOperators() {
        // Test $in operator
        let inType = PropertySubquerySet.type(for: "$in")
        XCTAssertEqual(inType, PropertySubqueryType.array)
        
        // Test $nin operator
        let ninType = PropertySubquerySet.type(for: "$nin")
        XCTAssertEqual(ninType, PropertySubqueryType.array)
    }
    
    func testSingleValueOperators() {
        // Test $gt operator
        let gtType = PropertySubquerySet.type(for: "$gt")
        XCTAssertEqual(gtType, PropertySubqueryType.singleValue)
        
        // Test $gte operator
        let gteType = PropertySubquerySet.type(for: "$gte")
        XCTAssertEqual(gteType, PropertySubqueryType.singleValue)
        
        // Test $lt operator
        let ltType = PropertySubquerySet.type(for: "$lt")
        XCTAssertEqual(ltType, PropertySubqueryType.singleValue)
        
        // Test $lte operator
        let lteType = PropertySubquerySet.type(for: "$lte")
        XCTAssertEqual(lteType, PropertySubqueryType.singleValue)
        
        // Test $ne operator
        let neType = PropertySubquerySet.type(for: "$ne")
        XCTAssertEqual(neType, PropertySubqueryType.singleValue)
    }
    
    func testSortOperators() {
        // Test unknown operators
        let sortType = PropertySubquerySet.type(for: "$sort")
        XCTAssertEqual(sortType, PropertySubqueryType.sort)
        
        // Test custom operators
        let customType = PropertySubquerySet.type(for: "$custom")
        XCTAssertEqual(customType, PropertySubqueryType.sort)
        
        // Test empty string
        let emptyType = PropertySubquerySet.type(for: "")
        XCTAssertEqual(emptyType, PropertySubqueryType.sort)
        
        // Test regular field names
        let fieldType = PropertySubquerySet.type(for: "name")
        XCTAssertEqual(fieldType, PropertySubqueryType.sort)
    }
    
    // MARK: - Comprehensive Operator Coverage
    
    func testMongoDBQueryOperators() {
        // Array operators
        XCTAssertEqual(PropertySubquerySet.type(for: "$in"), PropertySubqueryType.array)
        XCTAssertEqual(PropertySubquerySet.type(for: "$nin"), PropertySubqueryType.array)
        
        // Comparison operators
        XCTAssertEqual(PropertySubquerySet.type(for: "$gt"), PropertySubqueryType.singleValue)
        XCTAssertEqual(PropertySubquerySet.type(for: "$gte"), PropertySubqueryType.singleValue)
        XCTAssertEqual(PropertySubquerySet.type(for: "$lt"), PropertySubqueryType.singleValue)
        XCTAssertEqual(PropertySubquerySet.type(for: "$lte"), PropertySubqueryType.singleValue)
        XCTAssertEqual(PropertySubquerySet.type(for: "$ne"), PropertySubqueryType.singleValue)
        
        // Other operators should default to sort
        XCTAssertEqual(PropertySubquerySet.type(for: "$eq"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "$exists"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "$regex"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "$options"), PropertySubqueryType.sort)
    }
    
    // MARK: - Edge Cases
    
    func testCaseSensitivity() {
        // These should be treated as sort since they don't match exactly
        XCTAssertEqual(PropertySubquerySet.type(for: "$IN"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "$GT"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "$NIN"), PropertySubqueryType.sort)
    }
    
    func testOperatorsWithExtraCharacters() {
        XCTAssertEqual(PropertySubquerySet.type(for: "$in "), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: " $in"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "$in_extra"), PropertySubqueryType.sort)
    }
    
    func testSpecialCharactersAndUnicode() {
        XCTAssertEqual(PropertySubquerySet.type(for: "🔍"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "field_name"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "field-name"), PropertySubqueryType.sort)
        XCTAssertEqual(PropertySubquerySet.type(for: "field.name"), PropertySubqueryType.sort)
    }
}
