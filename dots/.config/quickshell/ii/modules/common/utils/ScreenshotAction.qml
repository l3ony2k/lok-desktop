pragma ComponentBehavior: Bound
pragma Singleton
import qs.modules.common
import qs.modules.common.utils
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import Qt.labs.synchronizer
import Quickshell

Singleton {
    id: root

    enum Action {
        Copy,
        Edit,
        CharRecognition,
        Record,
        RecordWithSound
    }

    function getCommand(x, y, width, height, screenshotPath, action, saveDir = "", recordRegion = "") {
        // Set command for action
        const rx = Math.round(x);
        const ry = Math.round(y);
        const rw = Math.round(width);
        const rh = Math.round(height);
        const cropBase = `magick ${StringUtils.shellSingleQuoteEscape(screenshotPath)} `
            + `-crop ${rw}x${rh}+${rx}+${ry} +repage`
        // The capture is a raw PPM (quick to write and read back); what leaves here is a PNG
        const cropToStdout = `${cropBase} -define png:compression-level=4 png:-`
        const cropInPlace = `${cropBase} '${StringUtils.shellSingleQuoteEscape(screenshotPath)}'`
        const cleanup = `rm '${StringUtils.shellSingleQuoteEscape(screenshotPath)}'`
        // Short message after the capture; -e: not kept in the notification list
        const say = (title, body = "") => `notify-send -e -t 2500 -a Screenshot '${title}' ${body}`
        const failed = say("Screenshot failed")
        const annotationCommand = `${Config.options.regionSelector.annotation.useSatty ? "satty" : "swappy"} -f -`;
        switch (action) {
            case ScreenshotAction.Action.Copy:
                if (saveDir === "") {
                    // not saving the screenshot, just copy to clipboard
                    return ["bash", "-c", `set -o pipefail; if ${cropToStdout} | wl-copy; then ${cleanup}; ${say("Screenshot copied")}; else ${failed}; fi`]
                    break;
                }
                return [
                    "bash", "-c",
                    `mkdir -p '${StringUtils.shellSingleQuoteEscape(saveDir)}' && \
                    saveFileName="screenshot-$(date '+%Y-%m-%d_%H.%M.%S').png" && \
                    savePath="${saveDir}/$saveFileName" && \
                    ${cropToStdout} | tee >(wl-copy) > "$savePath" && \
                    ${cleanup} && ${say("Screenshot copied and saved", '"$savePath"')} || ${failed}`
                ]

                break;
            case ScreenshotAction.Action.Edit:
                return ["bash", "-c", `${cropToStdout} | ${annotationCommand} && ${cleanup}`]
                break;
            case ScreenshotAction.Action.CharRecognition:
                return ["bash", "-c", `${cropInPlace} && t=$(tesseract '${StringUtils.shellSingleQuoteEscape(screenshotPath)}' stdout -c preserve_interword_spaces=1 -l $(tesseract --list-langs | awk 'NR>1 && $1 != "osd" {print $1}' | tr '\\n' '+' | sed 's/\\+$/\\n/')); ${cleanup}; if [ -n "$(tr -d '[:space:]' <<< "$t")" ]; then printf %s "$t" | wl-copy; ${say("Text copied", '"$(head -c 120 <<< "$t")"')}; else ${say("No text found")}; fi`]
                break;
            case ScreenshotAction.Action.Record:
                return ["bash", "-c", `${Directories.recordScriptPath} --region '${recordRegion}'`]
                break;
            case ScreenshotAction.Action.RecordWithSound:
                return ["bash", "-c", `${Directories.recordScriptPath} --region '${recordRegion}' --sound`]
                break;
            default:
                console.warn("[Region Selector] Unknown snip action, skipping snip.");
                return;
        }
    }
}
