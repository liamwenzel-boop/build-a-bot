import Foundation

/// Game data shared with the web version (BuildABot/Resources/game-data.json).
struct GameData: Codable {
    var version: Int
    var note: String
    var categories: [Category]
    var libraries: [Library]
    var eigenUsers: [String]
    var missions: [Mission]

    static func load(from url: URL) throws -> GameData {
        try JSONDecoder().decode(GameData.self, from: Data(contentsOf: url))
    }

    func library(_ id: String) -> Library? { libraryIndex[id] }
    func category(_ id: String) -> Category? { categories.first { $0.id == id } }
    func mission(_ id: String) -> Mission? { missions.first { $0.id == id } }

    private var libraryIndex: [String: Library] {
        Dictionary(uniqueKeysWithValues: libraries.map { ($0.id, $0) })
    }
}

struct Category: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var color: String   // "#rrggbb"
}

struct Library: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var category: String
    var provides: [String]
    var needs: [String]
    /// 0 = runs on CPU, 1 = NVIDIA GPU required, 2 = GPU strongly recommended
    var gpu: Int
    var blurb: String

    var requiresGPU: Bool { gpu == 1 }
}

struct Mission: Codable, Identifiable, Hashable {
    struct Step: Codable, Hashable {
        var label: String
        var capability: String
        var organ: String
    }
    var id: String
    var name: String
    var subtitle: String
    var gpu: Bool
    var hardware: String
    var steps: [Step]
    var expertBuild: [String]
    var why: String
    /// "web" = also in the browser game, "app" = app-only mission
    var origin: String
}

/// Robot body parts that light up. Category → organ follows the web game.
enum Organ: String, CaseIterable {
    case nerves, brain, eyes, place, arm, muscle, math, gym

    static func forCategory(_ c: String) -> Organ? {
        switch c {
        case "nerves": return .nerves
        case "orchestration": return .brain
        case "perception": return .eyes
        case "slam": return .place
        case "motion": return .arm
        case "control": return .muscle
        case "math": return .math
        case "sim": return .gym
        default: return nil
        }
    }
}

/// Plain-words names for capabilities, used in the codex.
enum Capability {
    static let words: [String: String] = [
        "comms": "talk between parts", "decide": "decide what to do next", "stages": "chain task stages",
        "planner": "path-planning algorithms", "arm": "plan arm motion", "smooth": "smooth trajectories",
        "fuse": "blend odometry and IMU", "localize": "know where it is", "map3d": "3D map",
        "backend": "SLAM back-end solver", "navigate": "drive to a goal", "vision": "image processing",
        "marker": "fiducial marker pose", "surface": "point-cloud surfaces", "mask": "object masks",
        "objpose": "6D object pose", "accel": "GPU-accelerated ROS 2", "joints": "drive the motors",
        "model": "kinematics and dynamics", "optbuild": "build optimisation problems", "mpc": "model predictive control",
        "linalg": "linear algebra", "lsq": "least squares", "qp": "quadratic programs", "collide": "collision checks",
        "practice": "practice in simulation",
    ]
    static func word(_ c: String) -> String { words[c] ?? c }
}
