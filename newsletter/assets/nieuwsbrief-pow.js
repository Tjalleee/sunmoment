/* Newsletter: the proof of work, in a Web Worker (started by
   nieuwsbrief.js). Own code in the style of ALTCHA: find the number n,
   0 ≤ n ≤ maxnumber, for which SHA-256(salt + n) equals the challenge the
   server sent. Takes well under a second; nothing leaves the browser until
   the form is sent. No network requests. */
"use strict";
self.onmessage = function (e) {
  var d = e.data || {};
  var enc = new TextEncoder();
  var want = String(d.challenge || "");
  var salt = String(d.salt || "");
  var max = Math.min(Number(d.maxnumber) || 0, 10000000);
  function hex(buf) {
    var b = new Uint8Array(buf), s = "";
    for (var i = 0; i < b.length; i++) s += (b[i] < 16 ? "0" : "") + b[i].toString(16);
    return s;
  }
  // In batches: many digests in flight at once is much faster than one by one.
  var BATCH = 500;
  function from(start) {
    if (start > max) { self.postMessage({ number: null }); return; }
    var jobs = [];
    var end = Math.min(start + BATCH - 1, max);
    for (var n = start; n <= end; n++) jobs.push(crypto.subtle.digest("SHA-256", enc.encode(salt + n)));
    Promise.all(jobs).then(function (hashes) {
      for (var i = 0; i < hashes.length; i++) {
        if (hex(hashes[i]) === want) { self.postMessage({ number: start + i }); return; }
      }
      from(end + 1);
    }, function () { self.postMessage({ number: null }); });
  }
  from(0);
};
