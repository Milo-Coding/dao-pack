/// Namespace for constants shared by the app and the Simulator.
public enum GameCore {
    /// Schema version written into every save file from the first commit (CLAUDE.md).
    /// Bump it whenever `meta.json` or `settings.json` change shape. `run.json` has its own.
    public static let saveSchemaVersion = 1

    /// Schema version of `run.json`. Version 2 (M13) fixed each Item's Tier and removed copy
    /// Refinement, so a Run saved under version 1 cannot carry on: it is abandoned on load and
    /// pays partial rewards (GDD 14k).
    public static let runSchemaVersion = 2

    /// Working title, shown on the Home screen until a real title is chosen.
    public static let title = "Dao Pack"
}
