import Foundation

enum JobStatus: Equatable {
    case idle
    case ready
    case running(progress: Double, step: Int, totalSteps: Int)
    case completed(url: URL)
    case failed(error: GenerationError)

    static func == (lhs: JobStatus, rhs: JobStatus) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.ready, .ready):
            return true
        case let (.running(lP, lS, lT), .running(rP, rS, rT)):
            return lP == rP && lS == rS && lT == rT
        case let (.completed(lURL), .completed(rURL)):
            return lURL == rURL
        case let (.failed(lErr), .failed(rErr)):
            return lErr.localizedDescription == rErr.localizedDescription
        default:
            return false
        }
    }

    var progress: Double {
        if case .running(let value, _, _) = self { return value }
        return 0
    }

    var isBusy: Bool {
        if case .running = self { return true }
        return false
    }

    var title: String {
        switch self {
        case .idle:
            return "Ready to generate"
        case .ready:
            return "Ready"
        case .running(_, let step, let total):
            return "Generating... step \(step)/\(total)"
        case .completed:
            return "Generation complete"
        case .failed(let error):
            return "Failed: \(error.localizedDescription)"
        }
    }
}

enum GenerationError: Error, LocalizedError {
    case noPrompt
    case invalidImage
    case pipelineUnavailable
    case pipelineFailed(String)

    var errorDescription: String? {
        switch self {
        case .noPrompt:
            return "Please type a prompt."
        case .invalidImage:
            return "Generated output is not a valid image."
        case .pipelineUnavailable:
            return "Model could not be loaded from bundle."
        case .pipelineFailed(let reason):
            return reason
        }
    }
}
