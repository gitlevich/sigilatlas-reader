#!/usr/bin/env swift

import CoreServices
import Foundation
import UniformTypeIdentifiers

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: set-default-handler.swift <Markup.app>\n".utf8))
    exit(64)
}

let appURL = URL(fileURLWithPath: CommandLine.arguments[1])
guard let bundle = Bundle(url: appURL),
      let bundleIdentifier = bundle.bundleIdentifier
else {
    FileHandle.standardError.write(Data("Cannot read app bundle identifier\n".utf8))
    exit(65)
}

LSRegisterURL(appURL as CFURL, true)

var contentTypes = Set([
    "net.daringfireball.markdown",
    "public.markdown"
])

for fileExtension in ["md", "markdown", "mdown", "mkd"] {
    if let contentType = UTType(filenameExtension: fileExtension) {
        contentTypes.insert(contentType.identifier)
    }
}

var failed: [(String, OSStatus)] = []
for contentType in contentTypes.sorted() {
    let status = LSSetDefaultRoleHandlerForContentType(
        contentType as CFString,
        LSRolesMask.all,
        bundleIdentifier as CFString
    )
    if status != noErr {
        failed.append((contentType, status))
    }
}

if !failed.isEmpty {
    for (contentType, status) in failed {
        FileHandle.standardError.write(Data("Failed to set \(contentType): \(status)\n".utf8))
    }
    exit(66)
}

FileHandle.standardOutput.write(
    Data("Markup is the default Markdown editor for: \(contentTypes.sorted().joined(separator: ", "))\n".utf8)
)
