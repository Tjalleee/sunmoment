# Security

Found a security problem in the app or in this code? Please do not open an
issue: issues are public. Use the contact section of
https://sunmoment.earth/#contact and say that it is about security.

What helps us:

- what someone could do with it, and what they need for that;
- the steps to see it happen, on which phone and version of the app;
- whether anyone else knows about it.

Test only with your own phones, homes and devices.

Only the newest version of the app gets fixes. The code that is most worth
a look: `app/lib/sync/` (sharing between the phones of a household,
encrypted) and `app/lib/devices/` (reading devices in your home).
