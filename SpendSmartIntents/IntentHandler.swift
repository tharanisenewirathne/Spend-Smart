import Intents
import AppIntents

// INExtension entry point — routes each INIntent to its handler.
// The LogExpenseIntent (AppIntents) is handled directly by SpendSmartShortcuts
// in the main app target; this class handles any legacy INIntent routing.
class IntentHandler: INExtension {
    override func handler(for intent: INIntent) -> Any {
        return self
    }
}
