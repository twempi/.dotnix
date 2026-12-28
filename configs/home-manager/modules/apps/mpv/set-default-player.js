// Makes mpv the default macOS app for the file extensions given as arguments.
ObjC.import("AppKit");
ObjC.import("CoreServices");

function run(extensions) {
  $.NSBundle.bundleWithPath(
    "/System/Library/Frameworks/UniformTypeIdentifiers.framework",
  ).load;
  const UTType = $.NSClassFromString("UTType");
  const workspace = $.NSWorkspace.sharedWorkspace;
  const allRoles = 0xffffffff;

  const failed = extensions.filter((extension) => {
    const type = UTType.typeWithFilenameExtension(extension);
    const app = workspace.URLForApplicationToOpenContentType(type);
    // macOS asks for confirmation on every change, so leave types that already use mpv alone.
    if (!app.isNil() && $.NSBundle.bundleWithURL(app).bundleIdentifier.js === "io.mpv") return false;
    return $.LSSetDefaultRoleHandlerForContentType(type.identifier, allRoles, $("io.mpv")) !== 0;
  });
  if (failed.length) throw new Error("not set: " + failed.join(" "));
}
