.pragma library

function whatsAppLines(body) {
    // Preserve real message boundaries when the sender already supplies them.
    if (!body || /[\n\r\u2028\u2029]/.test(body)) return body;
    const heading = body.match(/^(.+?\(\d+\s+messages?\):)\s*/i);
    if (!heading) return body;
    const messages = body.slice(heading[0].length);
    const firstSender = messages.match(/^([^:]{1,80}):\s/);
    const word = "[A-ZÀ-ÖØ-Þ][a-zà-öø-ÿ]+(?:[-'’][A-ZÀ-ÖØ-Þ]?[a-zà-öø-ÿ]+)*";
    let names = word + "(?:[ \\t]+" + word + "){1,3}";
    if (firstSender) {
        const escaped = firstSender[1].replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
        names = escaped + "|" + names;
    }
    const labels = new RegExp("(^|[ \\t]+)((?:" + names + "):[ \\t]+)", "g");
    return heading[1] + "\n" + messages.replace(labels, function(match, space, label, offset) {
        return (offset === 0 ? "" : "\n") + label;
    });
}
