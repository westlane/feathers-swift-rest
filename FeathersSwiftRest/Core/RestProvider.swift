//
//  RestProvider.swift
//  FeathersSwiftRest
//
//  Created by Brendan Conron on 5/16/17.
//  Copyright © 2017 FeathersJS. All rights reserved.
//

import Foundation
@preconcurrency import Alamofire
import Feathers
@preconcurrency import ReactiveSwift

final public class RestProvider: Provider, @unchecked Sendable {

    public var supportsRealtimeEvents: Bool {
        return false
    }

    public let baseURL: URL

    public init(baseURL: URL) {
        self.baseURL = baseURL
    }

    public final func setup(app: Feathers) {
        //no-op
    }

    public func request(endpoint: Endpoint) -> SignalProducer<Response, AnyFeathersError> {
        return SignalProducer { observer, lifetime in
            let vSelf = self
            let request = vSelf.buildRequest(from: endpoint)
            AF.request(request)
                .validate()
                .responseData { [weak self] response in
                    guard let vSelf = self else { return }
                    let result = vSelf.handleDataResponse(response)
                    switch result {
                    case .success(let response):
                        observer.send(value: response)
                        observer.sendCompleted()
                    case .failure(let error):
                        observer.send(error: error)
                    }
                }
        }
    }

    public final func authenticate(_ path: String, credentials: [String: Any]) -> SignalProducer<Response, AnyFeathersError> {
        return authenticationRequest(path: path, method: .post, parameters: credentials, encoding: URLEncoding.httpBody)
    }

    public func logout(path: String) -> SignalProducer<Response, AnyFeathersError> {
        return authenticationRequest(path: path, method: .delete, parameters: nil, encoding: URLEncoding.default)
    }

    public func on(event: String) -> Signal<[String : Any], Never> {
        return .empty
    }

    public func once(event: String) -> Signal<[String : Any], Never> {
        return .empty
    }

    public func off(event: String) {
        // no-op
    }

    // MARK: - Helpers

    /// Perform an authentication request.
    ///
    /// - Parameters:
    ///   - path: Authentication service path.
    ///   - method: HTTP method.
    ///   - parameters: Parameters.
    ///   - encoding: Parameter encoding.
    ///   - completion: Completion block.
    private func authenticationRequest(path: String, method: HTTPMethod, parameters: [String: Any]?, encoding: ParameterEncoding) -> SignalProducer<Response, AnyFeathersError>{
        return SignalProducer { observer, lifetime in
            let vSelf = self
            let pathString = vSelf.baseURL.absoluteString.last == "/" ? String(path.dropFirst()) : path
            
            // Create URLRequest manually to avoid Sendable issues
            var urlRequest = URLRequest(url: vSelf.baseURL.appendingPathComponent(pathString))
            urlRequest.httpMethod = method.rawValue
            
            // Handle parameters based on encoding
            if let params = parameters {
                do {
                    // Convert [String: Any] to [String: any Sendable] for Alamofire
                    // Bridging for Alamofire: values are JSON primitives at REST auth boundaries.
                    let sendableParams: [String: any Sendable] = params as! [String: any Sendable]
                    let encodedRequest = try encoding.encode(urlRequest, with: sendableParams)
                    AF.request(encodedRequest)
                        .validate()
                        .responseData { response in
                            let result = vSelf.handleDataResponse(response)
                            switch result {
                            case .success(let response):
                                observer.send(value: response)
                                observer.sendCompleted()
                            case .failure(let error):
                                observer.send(error: error)
                            }
                        }
                } catch {
                    observer.send(error: AnyFeathersError(FeathersNetworkError(error: error)))
                }
            } else {
                AF.request(urlRequest)
                    .validate()
                    .responseData { response in
                        let result = vSelf.handleDataResponse(response)
                        switch result {
                        case .success(let response):
                            observer.send(value: response)
                            observer.sendCompleted()
                        case .failure(let error):
                            observer.send(error: error)
                        }
                    }
            }
        }
    }

    /// Handle the data response from an Alamofire request.
    ///
    /// - Parameter dataResponse: Alamofire data response.
    /// - Returns: Result with an error or a successful response.
    private func handleDataResponse(_ dataResponse: AFDataResponse<Data>) -> Result<Response, AnyFeathersError> {
        // Preserve Feathers error JSON (message, name, …) from 4xx/5xx bodies.
        if let statusCode = dataResponse.response?.statusCode, statusCode >= 400 {
            let detail = FeathersHTTPErrorDetail.make(statusCode: statusCode, data: dataResponse.data)
            return .failure(AnyFeathersError(FeathersNetworkError.underlying(detail)))
        } else if let error = dataResponse.error {
            // If the data response has an error, wrap it and return it.
            return .failure(AnyFeathersError(FeathersNetworkError(error: error)))
        } else if let data = dataResponse.data {
            // Parse JSON from data
            do {
                let value = try JSONSerialization.jsonObject(with: data, options: [])
                return handleJSONResponse(value)
            } catch {
                return .failure(AnyFeathersError(FeathersNetworkError(error: error)))
            }
        }
        return .failure(AnyFeathersError(FeathersNetworkError.unknown))
    }
    
    /// Handle the parsed JSON response.
    ///
    /// - Parameter value: Parsed JSON value.
    /// - Returns: Result with an error or a successful response.
    func handleJSONResponse(_ value: Any) -> Result<Response, AnyFeathersError> {
        // If the response value is an array, there is no pagination.
        if let jsonArray = value as? [Any] {
            return .success(Response(pagination: nil, data: .list(jsonArray)))
        } else if let jsonDictionary = value as? [String: Any] {
            // If the value is a json dictionary, it can be one of two cases:
            // 1: The json object is wrapping the data with pagination information
            // 2: The response is returning an object right from the server i.e. a GET, POST, etc
            if let skip = paginationInt(jsonDictionary["skip"]),
                let limit = paginationInt(jsonDictionary["limit"]),
                let total = paginationInt(jsonDictionary["total"]),
                let dataArray = jsonDictionary["data"] as? [Any] {
                return .success(Response(pagination: Pagination(total: total, limit: limit, skip: skip), data: .list(dataArray)))
            } else {
                return .success(Response(pagination: nil, data: .object(value)))
            }
        }
        return .failure(AnyFeathersError(FeathersNetworkError.unknown))
    }

    private func paginationInt(_ value: Any?) -> Int? {
        if let number = value as? Int { return number }
        if let number = value as? NSNumber { return number.intValue }
        if let number = value as? Double { return Int(number) }
        return nil
    }

    /// Build a request from the given endpiont.
    ///
    /// - Parameter endpoint: Request endpoint.
    /// - Returns: Request object.
    private func buildRequest(from endpoint: Endpoint) -> URLRequest {
        var urlRequest = URLRequest(url: endpoint.url)
        urlRequest.httpMethod = endpoint.method.httpMethod.rawValue
        if let accessToken = endpoint.accessToken {
            urlRequest.allHTTPHeaderFields = [endpoint.authenticationConfiguration.header: "Bearer \(accessToken)"]
        }
        urlRequest.addValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = endpoint.method.data != nil ? try? JSONSerialization.data(withJSONObject: endpoint.method.data!, options: []) : nil
        return urlRequest
    }

}

fileprivate extension Service.Method {

    var httpMethod: HTTPMethod {
    /// Mapping of feathers method to http method
        switch self {
        case .find: return .get
        case .get: return .get
        case .create: return .post
        case .update: return .put
        case .patch: return .patch
        case .remove: return .delete
        }
    }

}

fileprivate extension URL {

    /// Create a url by appending query parameters.
    ///
    /// - Parameter parameters: Query parameters.
    /// - Returns: New url with query parameters appended to the end.
    func URLByAppendingQueryParameters(parameters: [String: Any]) -> URL? {
        guard var urlComponents = URLComponents(url: self, resolvingAgainstBaseURL: true) else {
            return self
        }
        var items: [URLQueryItem] = []
        
        for (key, value) in parameters {
            if let valueDict = value as? [String: Any] {
                let valueDictKeys = Array(valueDict.keys)
                for nestedKey in valueDictKeys {
                    let type = PropertySubquerySet.type(for: nestedKey)
                    switch type {
                    case .array:
                        guard let valuesArray = valueDict[nestedKey] as? [String] else {
                            continue
                        }
                        for (index, object) in valuesArray.enumerated() {
                            items.append(URLQueryItem(name: "\(key)[\(nestedKey)][\(index)]", value: "\(object)"))
                        }
                    case .singleValue:
                        items.append(URLQueryItem(name: "\(key)[\(nestedKey)]", value: "\(valueDict[nestedKey]!)"))
                    case .sort:
                        items.append(URLQueryItem(name: "\(key)[\(nestedKey)]", value: "\(valueDict[nestedKey]!)"))
                    }
                }
            } else {
                items.append(URLQueryItem(name: key, value: "\(value)"))
            }
        }
        urlComponents.queryItems = items
        return urlComponents.url
    }
    
}

fileprivate extension Endpoint {

    var url: URL {
    /// Builds url according to endpoints' method
        var url = baseURL.appendingPathComponent(path)
        switch method {
        case .get(let id, _):
            url = url.appendingPathComponent(id)
        case .update(let id, _, _),
             .patch(let id, _, _),
             .remove(let id, _):
            url = id != nil ? url.appendingPathComponent(id!) : url
        default: break
        }
        url = method.parameters != nil ? (url.URLByAppendingQueryParameters(parameters: method.parameters!) ?? url) : url
        return url
    }
}

public extension Service.Method {

    var id: String? {
        switch self {
        case .get(let id, _): return id
        case .update(let id, _, _),
             .patch(let id, _, _): return id
        case .remove(let id, _): return id
        default: return nil
        }
    }

    var parameters: [String: Any]? {
        switch self {
        case .find(let query): return query?.serialize()
        case .get(_, let query): return query?.serialize()
        case .create(_, let query): return query?.serialize()
        case .update(_, _, let query): return query?.serialize()
        case .patch(_, _, let query): return query?.serialize()
        case .remove(_, let query): return query?.serialize()
        }
    }

    var data: [String: Any]? {
        switch self {
        case .create(let data, _): return data
        case .update(_, let data, _): return data
        case .patch(_, let data, _): return data
        default: return nil
        }
    }
    
}

