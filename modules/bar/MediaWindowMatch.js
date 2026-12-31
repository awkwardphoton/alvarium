.pragma library
function normalized(value) { return String(value || "").toLowerCase().replace(/\.desktop$/, "").trim(); }
function find(windows, player, desktopId) {
    if (!player) return null;
    const ids=[player.desktopEntry, desktopId].map(normalized).filter(Boolean);
    const identity=normalized(player.identity);
    const title=normalized(player.trackTitle);
    let best=null, bestScore=0;
    for (const window of windows) {
        const appId=normalized(window.appId), caption=normalized(window.title);
        let score=ids.includes(appId) && appId ? 100 : 0;
        if (identity && caption===identity) score=Math.max(score,90);
        else if (identity && caption.includes(identity)) score=Math.max(score,70);
        // Track title disambiguates multiple browser/player windows, but cannot
        // make an unrelated window (such as a text editor) a match on its own.
        if (score && title && caption.includes(title)) score+=60;
        if (score>bestScore) { best=window;bestScore=score; }
    }
    return best;
}
