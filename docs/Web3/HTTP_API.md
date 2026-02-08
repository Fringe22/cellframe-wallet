# Cellframe Wallet HTTP Web3 API

Client documentation for integrating dApps with Cellframe Wallet via HTTP protocol.

---

## Overview

Cellframe Wallet exposes an HTTP API on `localhost:8045` that allows dApps (web applications, browser extensions, desktop clients) to interact with the wallet: query balances, send transactions, manage tokens, and more.

All interactions follow a session-based model:
1. Client sends a **Connect** request
2. User approves the connection in the wallet UI
3. Client receives a **session token**
4. Client uses the token for all subsequent requests
5. Requests that modify state (e.g. sending a transaction) require **user approval** unless the client provides a valid **cryptographic signature**

---

## Connection Flow

### Step 1: Connect Request

```
GET /?method=Connect&name=MyDApp&url=https://mydapp.com&description=My+awesome+dApp HTTP/1.1
Origin: https://mydapp.com
```

Or as POST with JSON body:

```json
POST / HTTP/1.1
Content-Type: application/json

{
    "method": "Connect",
    "name": "MyDApp",
    "url": "https://mydapp.com",
    "description": "My awesome dApp",
    "icons": ["https://mydapp.com/icon.png"]
}
```

#### Connect Parameters

| Parameter       | Type     | Required | Description                                                                                         |
|-----------------|----------|----------|-----------------------------------------------------------------------------------------------------|
| `name`          | string   | Yes      | Human-readable dApp name displayed to the user                                                      |
| `url`           | string   | No       | dApp URL                                                                                            |
| `description`   | string   | No       | Short dApp description                                                                              |
| `icons`         | array    | No       | Array of icon URLs for the approval dialog                                                          |
| `methods`       | array    | No       | Allowed methods for this session (empty = all). Example: `["GetWallets", "GetWalletInfo"]`          |
| `pKeyHashCert`  | string   | No       | Public key hash of the certificate for signed requests (see [Signed Requests](#signed-requests))     |
| `lifetimeDays`  | number   | No       | Session lifetime in days. Only applies when `pKeyHashCert` is provided. See [Session Lifetime](#session-lifetime) |

### Step 2: User Approval

After the wallet receives the Connect request, the user sees a confirmation dialog with:
- dApp name, URL, description, icon
- List of requested methods (if restricted)
- Session lifetime (only if explicitly specified with `pKeyHashCert`)

The user selects which wallets to share and approves or rejects the connection.

**The client must keep the HTTP connection open while waiting for the user's decision.** The response will arrive once the user acts.

### Step 3: Receive Session Token

On approval, the wallet responds:

```json
{
    "status": "ok",
    "data": {
        "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
        "persistent": false
    }
}
```

If the session has a specified lifetime (with `pKeyHashCert` and `lifetimeDays > 0`):

```json
{
    "status": "ok",
    "data": {
        "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
        "persistent": true,
        "lifetimeDays": 30,
        "expiresAt": 1740000000
    }
}
```

| Field          | Type    | Description                                                              |
|----------------|---------|--------------------------------------------------------------------------|
| `id`           | string  | Session token. Use this in all subsequent requests                       |
| `persistent`   | boolean | `true` if the session survives wallet restarts (requires `pKeyHashCert`) |
| `lifetimeDays` | number  | Session lifetime in days (only present if > 0)                           |
| `expiresAt`    | number  | Unix timestamp when session expires (only present if lifetime is set)    |

On rejection:

```json
{
    "status": "bad",
    "errorMessage": "Connection denied"
}
```

---

## Session Lifetime

Session lifetime depends on the Connect parameters:

| `pKeyHashCert` | `lifetimeDays` | Lifetime               | Persistent | Approval dialog shows lifetime |
|:--------------:|:--------------:|------------------------|:----------:|:------------------------------:|
| not set        | any value      | Until app closes        | No         | No                             |
| set            | not specified   | Until app closes        | No         | No                             |
| set            | 30 (example)   | 30 days                 | Yes        | Yes ("30 days")                |

**Key rules:**
- Without `pKeyHashCert`, the session is always **memory-only** (not saved to disk) and lives until the wallet application closes, regardless of `lifetimeDays`.
- With `pKeyHashCert` and explicit `lifetimeDays > 0`, the session is **persistent** (saved to disk, survives wallet restarts) and expires after the specified number of days.
- With `pKeyHashCert` but without `lifetimeDays` (or `lifetimeDays = 0`), the session is memory-only and lives until the wallet closes.

---

## Making Requests

### GET Format

```
GET /?method=GetWallets&id=SESSION_TOKEN HTTP/1.1
```

### POST Format

```json
POST / HTTP/1.1
Content-Type: application/json

{
    "method": "GetWallets",
    "id": "SESSION_TOKEN"
}
```

### Request Parameters

| Parameter  | Type   | Required | Description                                     |
|------------|--------|----------|-------------------------------------------------|
| `method`   | string | Yes      | Method name to call                             |
| `id`       | string | Yes*     | Session token from Connect response. *Some methods work without a session (e.g. `getMethods`) |
| `sign`     | string | No       | Request signature in base64url (see [Signed Requests](#signed-requests)) |
| Other      | varies | Varies   | Method-specific parameters                      |

### Response Format

**Success:**
```json
{
    "status": "ok",
    "data": { ... }
}
```

**Error:**
```json
{
    "status": "bad",
    "errorMessage": "Error description"
}
```

---

## Signed Requests

Signed requests allow **skipping user approval** for operations that would normally require confirmation (e.g. sending transactions). This is useful for trusted applications that have pre-established a certificate-based session.

### How It Works

1. During Connect, the client provides `pKeyHashCert` - the hash of the public key from a Cellframe certificate
2. When making a request, the client **signs the request data** with the corresponding private key
3. The wallet verifies the signature and, if valid, executes the command without showing an approval dialog to the user

### Signature Generation

The client must:

1. **Build the data string** to sign
2. **Sign it** with the private key of the certificate whose public key hash was provided during Connect
3. **Encode the signature** in base64url format
4. **Include the signature** in the request

#### Building the Signed Data String

The signed data string is a URL-encoded query string containing **all request parameters except `sign`**.

**For GET requests:**

Take the full query string and remove the `sign` parameter:

```
Original:  method=SendTx&id=TOKEN&wallet=main&network=Backbone&sign=SIGNATURE
Signed:    method=SendTx&id=TOKEN&wallet=main&network=Backbone
```

**For POST requests:**

Reconstruct the query string from the JSON body (excluding `sign`). Parameters are ordered as:
1. `method` (first)
2. `id` (second)
3. All other parameters sorted alphabetically by key

```
JSON body: {"method":"SendTx","id":"TOKEN","wallet":"main","network":"Backbone","sign":"..."}
Signed:    method=SendTx&id=TOKEN&network=Backbone&wallet=main
```

The string is URL-encoded using `QUrl::FullyEncoded` encoding rules (percent-encoding for special characters).

#### Signing the Data

The data string (as UTF-8 bytes) must be signed using the private key from the Cellframe certificate. The resulting signature is a serialized `dap_sign_t` structure that contains:
- The signature type
- The cryptographic signature itself
- The public key

#### Including the Signature

**In the query string (GET):**
```
GET /?method=SendTx&id=TOKEN&wallet=main&network=Backbone&sign=BASE64URL_SIGNATURE
```

**In the JSON body (POST):**
```json
{
    "method": "SendTx",
    "id": "TOKEN",
    "wallet": "main",
    "network": "Backbone",
    "sign": "BASE64URL_SIGNATURE"
}
```

**In the HTTP header (fallback):**
```
X-Signature: BASE64URL_SIGNATURE
```

The signature encoding is **base64url without padding** (`QByteArray::Base64UrlEncoding | QByteArray::OmitTrailingEquals`).

### Verification Process

The wallet performs the following checks in order:

1. **Session validation** - the request must come from a Web3 session that has a `pKeyHashCert`
2. **Method authorization** - if the session has a restricted `methods` list, the called method must be in that list
3. **Signature decoding** - the `sign` value is decoded from base64url
4. **Data reconstruction** - the signed data string is reconstructed from the request parameters (without `sign`)
5. **Cryptographic verification** - `dap_sign_verify()` checks that the signature is valid for the given data using the public key embedded in the signature
6. **Public key match** - the hash of the public key extracted from the signature is compared with the `pKeyHashCert` stored in the session

If **all checks pass**, the operation executes immediately without user approval.
If **any check fails**, the standard approval dialog is shown to the user.

```
Client Request
    |
    v
[Has signature?] --No--> [Show approval dialog]
    |
    Yes
    |
    v
[Session has pKeyHashCert?] --No--> [Show approval dialog]
    |
    Yes
    |
    v
[Method in allowed list?] --No--> [Reject: method not allowed]
    |
    Yes (or no restrictions)
    |
    v
[Decode base64url signature] --Fail--> [Show approval dialog]
    |
    Ok
    |
    v
[dap_sign_verify(signature, data)] --Fail--> [Show approval dialog]
    |
    Ok
    |
    v
[Hash(pubkey from signature) == pKeyHashCert?] --No--> [Show approval dialog]
    |
    Yes
    |
    v
[Execute without approval]
```

### Security Considerations

- The private key **never leaves the client**. Only the public key hash is shared during Connect.
- Each request signature covers the **exact parameters** of that specific request, preventing replay of signatures for different operations.
- The signature includes the session token (`id`), binding it to a specific session.
- The `pKeyHashCert` is verified by the wallet during the initial Connect approval, so the user explicitly trusts this specific certificate.

---

## Example: Full Integration

### 1. Simple Session (No Signature)

```javascript
// Connect
const connectResponse = await fetch("http://localhost:8045/?method=Connect&name=MyDApp");
const connectData = await connectResponse.json();
const token = connectData.data.id;

// Query wallets (read-only, no approval needed)
const walletsResponse = await fetch(`http://localhost:8045/?method=GetWallets&id=${token}`);
const wallets = await walletsResponse.json();

// Send transaction (will show approval dialog to user)
const txResponse = await fetch(`http://localhost:8045/?method=SendTx&id=${token}&wallet=main&network=Backbone&...`);
```

### 2. Persistent Session with Signed Requests

```javascript
// Connect with certificate
const connectResponse = await fetch("http://localhost:8045/?method=Connect" +
    "&name=TrustedBot" +
    "&pKeyHashCert=0x1234ABCD..." +
    "&lifetimeDays=30" +
    "&methods=GetWallets,GetWalletInfo,SendTx");
const connectData = await connectResponse.json();
const token = connectData.data.id;
// Session is persistent - survives wallet restarts for 30 days

// Signed request - executes WITHOUT user approval
const params = `method=SendTx&id=${token}&wallet=main&network=Backbone&amount=100`;
const signature = signWithCellframeCert(params);  // sign using your private key
const response = await fetch(`http://localhost:8045/?${params}&sign=${signature}`);
```

---

## Error Handling

| Error                     | Description                                                        |
|---------------------------|--------------------------------------------------------------------|
| `Session expired`         | Session has exceeded its lifetime. Send a new Connect request.     |
| `Connection denied`       | User rejected the Connect request.                                 |
| `Method not allowed`      | The called method is not in the session's allowed methods list.     |
| `Unknown method`          | The requested method does not exist.                               |
| `No valid session`        | The provided session token is invalid or unknown.                  |

---

## Notes

- The HTTP API is intended for **localhost connections only**. There is no encryption because communication happens within the same machine.
- Each Connect request creates a **new connection proposal**. There is no automatic reuse of existing sessions.
- Sessions without `pKeyHashCert` are stored only in memory and are lost when the wallet application closes.
- The wallet may block connections from specific origins via a site blocklist.
