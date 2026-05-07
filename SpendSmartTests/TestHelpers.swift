import CoreData
@testable import Spend_Smart

// iOS 26 SDK introduced a `Category` type that conflicts with the Core Data entity.
// Declare the disambiguation once here; all other test files share it via the module.
typealias SSCategory = Spend_Smart.Category
