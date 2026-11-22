/// Namespace for constants shared by the app and the Simulator.
public enum GameCore {
    /// Schema version written into every save file from the first commit (CLAUDE.md).
    /// Bump it whenever `run.json`, `meta.json` or `settings.json` change shape.
    public static let saveSchemaVersion = 1

    /// Working title, shown on the Home screen until a real title is chosen.
    public static let title = "Dao Pack"
}
