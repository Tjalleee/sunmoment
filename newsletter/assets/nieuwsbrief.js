/* Newsletter: makes the sign-up form nicer.
   The form works without this file (a plain POST; the server then asks
   for one more click). With it: the answer appears under the form, and a
   small proof of work (nieuwsbrief-pow.js, in a Web Worker) shows the
   server that a real browser sent it, instead of a puzzle for people.
   Network: only to /nieuwsbrief/aanmelden.php on this same site, and only
   after the visitor starts using the form. No cookies, nothing stored. */
(function () {
  "use strict";
  var form = document.querySelector("form.nb-form[data-pow]");
  if (!form || !window.fetch || !window.Worker || !window.URLSearchParams ||
      !window.crypto || !window.crypto.subtle || !window.Promise) return;

  var input = form.querySelector('input[name="email"]');
  var err = form.querySelector(".nb-error");
  var status = form.querySelector(".nb-status");
  var button = form.querySelector('button[type="submit"]');
  var workerUrl = form.getAttribute("data-pow");
  var MIN_WAIT = 3500; // the server wants at least 3 s between token and sending
  form.noValidate = true; // our own, accessible error text instead of the bubble

  // Trusted Types (the CSP requires them): one policy that only lets
  // through the address of our own worker.
  var policy = null;
  function scriptUrl() {
    if (!window.trustedTypes || !window.trustedTypes.createPolicy) return workerUrl;
    if (!policy) {
      policy = window.trustedTypes.createPolicy("newsletter-pow", {
        createScriptURL: function (u) {
          if (u === workerUrl && /^\/assets\/nieuwsbrief-pow\.js(\?v=[0-9a-f]+)?$/.test(u)) return u;
          throw new TypeError("blocked");
        }
      });
    }
    return policy.createScriptURL(workerUrl);
  }

  function solve(c) {
    return new Promise(function (resolve, reject) {
      var w;
      try { w = new Worker(scriptUrl()); } catch (e) { reject(e); return; }
      w.onmessage = function (e) {
        w.terminate();
        if (e.data && typeof e.data.number === "number") resolve(e.data.number);
        else reject(new Error("no solution"));
      };
      w.onerror = function () { w.terminate(); reject(new Error("worker")); };
      w.postMessage({ salt: c.salt, challenge: c.challenge, maxnumber: c.maxnumber });
    });
  }

  // Starts when the visitor first uses the form; one challenge at a time.
  var pending = null;
  function start() {
    if (pending) return pending;
    var got = Date.now();
    pending = fetch(form.action + "?a=challenge", {
      headers: { Accept: "application/json" }, credentials: "omit", cache: "no-store"
    }).then(function (r) {
      if (!r.ok) throw new Error("challenge " + r.status);
      return r.json();
    }).then(function (c) {
      got = Date.now();
      return solve(c).then(function (n) { return { c: c, n: n, got: got }; });
    });
    pending.catch(function () { pending = null; });
    return pending;
  }
  form.addEventListener("focusin", function () { start().catch(function () {}); });

  function showError(text) {
    err.textContent = text;
    err.hidden = false;
    input.setAttribute("aria-invalid", "true");
    input.setAttribute("aria-describedby", "nb-error nb-consent");
    input.focus();
  }
  function clearError() {
    err.hidden = true;
    err.textContent = "";
    input.removeAttribute("aria-invalid");
    input.setAttribute("aria-describedby", "nb-consent");
  }
  function busy(on) {
    button.disabled = on;
    form.setAttribute("aria-busy", on ? "true" : "false");
    status.textContent = on ? form.getAttribute("data-sending") : "";
  }
  function plainPost() {
    // Something in the browser did not work: send the form the plain way.
    HTMLFormElement.prototype.submit.call(form);
  }
  function wait(ms) { return new Promise(function (r) { setTimeout(r, Math.max(0, ms)); }); }

  function send(sol, retried) {
    var body = new URLSearchParams(new FormData(form));
    body.set("form_token", sol.c.form_token);
    body.set("pow_salt", sol.c.salt);
    body.set("pow_challenge", sol.c.challenge);
    body.set("pow_signature", sol.c.signature);
    body.set("pow_number", String(sol.n));
    return wait(MIN_WAIT - (Date.now() - sol.got)).then(function () {
      return fetch(form.action, {
        method: "POST", body: body, credentials: "omit", cache: "no-store",
        headers: { Accept: "application/json" }
      });
    }).then(function (r) {
      return r.json().then(function (d) { return { status: r.status, d: d }; });
    }).then(function (res) {
      if (res.status === 409 && !retried) {
        pending = null;
        return start().then(function (s) { return send(s, true); });
      }
      return res;
    });
  }

  form.addEventListener("submit", function (e) {
    e.preventDefault();
    clearError();
    if (!input.value.trim() || !input.checkValidity()) {
      showError(form.getAttribute("data-invalid"));
      return;
    }
    busy(true);
    start().then(function (sol) { return send(sol, false); }).then(function (res) {
      busy(false);
      var d = res.d || {};
      if (d.ok) {
        form.classList.add("nb-done");
        status.textContent = d.message;
        status.focus();
      } else if (d.field === "email") {
        showError(d.message);
      } else {
        status.textContent = d.message || form.getAttribute("data-failed");
      }
      pending = null;
    }, function () {
      busy(false);
      plainPost();
    });
  });
})();
