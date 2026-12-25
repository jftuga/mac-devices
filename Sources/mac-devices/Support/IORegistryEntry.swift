// Wraps an IOKit registry entry so its reference is released automatically.
// Collectors use it to find services by class, read properties and walk up to parent entries.
import Foundation
import IOKit

/// An owned reference to an entry in the IOKit registry.
final class IORegistryEntry {
    let object: io_registry_entry_t

    /// Takes ownership of an entry that was returned with a +1 reference.
    init(owning object: io_registry_entry_t) {
        self.object = object
    }

    deinit {
        IOObjectRelease(object)
    }

    /// The entry's direct parent in the service plane, or nil at the root.
    var parent: IORegistryEntry? {
        var parentObject: io_registry_entry_t = 0
        guard IORegistryEntryGetParentEntry(object, kIOServicePlane, &parentObject) == KERN_SUCCESS else { return nil }
        return IORegistryEntry(owning: parentObject)
    }

    /// The entry followed by its parents, up to the root.
    var lineage: some Sequence<IORegistryEntry> {
        sequence(first: self, next: \.parent)
    }

    /// Finds all registered services of a class, including its subclasses.
    static func services(ofClass className: String) throws -> [IORegistryEntry] {
        var iterator: io_iterator_t = 0
        let status = IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(className), &iterator)
        guard status == KERN_SUCCESS else { throw CollectorError.systemCall(operation: "IOServiceGetMatchingServices(\(className))", status: status) }
        defer { IOObjectRelease(iterator) }
        var entries: [IORegistryEntry] = []
        while case let object = IOIteratorNext(iterator), object != 0 {
            entries.append(IORegistryEntry(owning: object))
        }
        return entries
    }

    /// Finds the entry at a path that starts with its plane, such as "IODeviceTree:/product", or returns nil when there is none.
    static func entry(atPath path: String) -> IORegistryEntry? {
        let object = IORegistryEntryFromPath(kIOMainPortDefault, path)
        return object == 0 ? nil : IORegistryEntry(owning: object)
    }

    /// Reads a property, returning nil when it is absent or has a different type.
    func property<Value>(_ key: String, as type: Value.Type = Value.self) -> Value? {
        IORegistryEntryCreateCFProperty(object, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Value
    }

    /// Reads a property from the entry or the nearest parent that has it.
    func inheritedProperty<Value>(_ key: String, as type: Value.Type = Value.self) -> Value? {
        for entry in lineage {
            if let value: Value = entry.property(key) { return value }
        }
        return nil
    }

    /// Reports whether the entry is an instance of a class or one of its subclasses.
    func conforms(to className: String) -> Bool {
        IOObjectConformsTo(object, className) != 0
    }
}
