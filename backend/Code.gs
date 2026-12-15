/**
 * AMIR OS — Google Apps Script Web App backend.
 *
 * Google Sheets is the single central database. Every request/response uses
 * the agreed envelope:
 *
 *   request : {action, accessToken, deviceId, requestId, payload,
 *              timestamp, schemaVersion}
 *   response: {success, data, error:{code,message}, serverTimestamp,
 *              schemaVersion}
 *
 * Security notes
 *  - Passwords are stored as SHA-256(pepper + salt + password); the pepper
 *    lives in Script Properties, never in the sheet.
 *  - Only SHA-256 hashes of tokens are stored; raw tokens exist on clients.
 *  - LockService serialises all writes, CacheService provides read caching
 *    and best-effort rate limiting, and request ids give idempotency.
 *
 * Setup (once):
 *   1. Extensions > Apps Script, paste this file.
 *   2. Run  setup()          -> creates the spreadsheet + all sheets.
 *   3. Run  createUser(user, pass, 'Display Name')  -> creates the account.
 *   4. Deploy > New deployment > Web app
 *        Execute as : Me
 *        Who has access : Anyone
 *   5. Copy the /exec URL into AMIR OS > Settings > Server Connection.
 */

var SCHEMA_VERSION = 1;
var ACCESS_TTL_SEC = 60 * 30;          // 30 minutes
var REFRESH_TTL_SEC = 60 * 60 * 24 * 30; // 30 days
var RATE_LIMIT_PER_MIN = 180;
var PULL_DEFAULT_LIMIT = 500;
var PULL_MAX_LIMIT = 2000;
var PUSH_MAX_OPS = 200;
var IDEMPOTENCY_TTL_SEC = 300;

// ------------------------------------------------------------------
// Errors
// ------------------------------------------------------------------
function ApiError(code, message) {
  this.code = code;
  this.message = message;
  this.isApiError = true;
}
ApiError.prototype.toString = function () {
  return this.code + ': ' + this.message;
};

function fail(code, message) {
  throw new ApiError(code, message);
}

// ------------------------------------------------------------------
// Sheet / entity definitions
// ------------------------------------------------------------------
var SHEET_DEFS = {
  Users: ['user_id', 'username', 'username_lower', 'password_hash', 'salt',
          'display_name', 'role', 'created_at', 'updated_at', 'version', 'deleted'],
  Devices: ['device_id', 'user_id', 'device_name', 'platform', 'last_seen_at',
            'created_at', 'updated_at', 'version', 'deleted'],
  Tokens: ['token_id', 'user_id', 'device_id', 'type', 'token_hash',
           'expires_at', 'revoked', 'created_at', 'last_used_at'],
  Activity_Log: ['id', 'user_id', 'action', 'entity', 'entity_id', 'detail', 'created_at'],
  Sync_Log: ['id', 'user_id', 'device_id', 'action', 'entity', 'count', 'status', 'created_at'],
  User_Settings: ['user_id', 'key', 'value', 'updated_at'],

  Tasks: ['id', 'user_id', 'title', 'notes', 'project_id', 'category', 'priority',
          'status', 'start_date', 'due_date', 'scheduled_time', 'recurring',
          'parent_id', 'completed_at', 'created_at', 'updated_at', 'version', 'deleted'],
  Projects: ['id', 'user_id', 'name', 'description', 'objective', 'budget',
             'currency', 'status', 'progress', 'start_date', 'due_date', 'color',
             'created_at', 'updated_at', 'version', 'deleted'],
  Notes: ['id', 'user_id', 'title', 'body', 'folder', 'tags', 'pinned',
          'created_at', 'updated_at', 'version', 'deleted'],
  Calendar: ['id', 'user_id', 'title', 'start_at', 'end_at', 'all_day', 'location',
             'category', 'reminder_at', 'notes', 'project_id',
             'created_at', 'updated_at', 'version', 'deleted'],
  Accounts: ['id', 'user_id', 'name', 'kind', 'opening_balance', 'currency',
             'created_at', 'updated_at', 'version', 'deleted'],
  Finance: ['id', 'user_id', 'type', 'amount', 'category', 'account_id',
            'project_id', 'description', 'occurred_at',
            'created_at', 'updated_at', 'version', 'deleted'],
  Contacts: ['id', 'user_id', 'name', 'phone', 'email', 'category', 'notes',
             'last_contact_at', 'created_at', 'updated_at', 'version', 'deleted'],
  Notifications: ['id', 'user_id', 'kind', 'title', 'body', 'ref_type', 'ref_id',
                  'scheduled_at', 'read_at', 'created_at', 'updated_at',
                  'version', 'deleted'],
  Files_Metadata: ['id', 'user_id', 'name', 'mime_type', 'size', 'drive_file_id',
                   'created_at', 'updated_at', 'version', 'deleted'],
  Habits: ['id', 'user_id', 'name', 'frequency', 'target', 'streak', 'best_streak',
           'last_done_at', 'created_at', 'updated_at', 'version', 'deleted'],
  Goals: ['id', 'user_id', 'title', 'horizon', 'category', 'status', 'progress',
          'due_at', 'created_at', 'updated_at', 'version', 'deleted'],
  Businesses: ['id', 'user_id', 'name', 'slug', 'description', 'status',
               'created_at', 'updated_at', 'version', 'deleted'],
  Health_Logs: ['id', 'user_id', 'day', 'metric', 'value', 'note',
                'created_at', 'updated_at', 'version', 'deleted']
};

/** entity name -> {sheet, required payload keys} */
var ENTITIES = {
  tasks:         { sheet: 'Tasks',         required: ['title'] },
  projects:      { sheet: 'Projects',      required: ['name'] },
  notes:         { sheet: 'Notes',         required: ['title'] },
  events:        { sheet: 'Calendar',      required: ['title', 'start_at'] },
  accounts:      { sheet: 'Accounts',      required: ['name'] },
  transactions:  { sheet: 'Finance',       required: ['type', 'amount'] },
  contacts:      { sheet: 'Contacts',      required: ['name'] },
  notifications: { sheet: 'Notifications', required: ['title'] },
  habits:        { sheet: 'Habits',        required: ['name'] },
  goals:         { sheet: 'Goals',         required: ['title'] },
  files:         { sheet: 'Files_Metadata', required: ['name'] },
  businesses:    { sheet: 'Businesses',    required: ['name'] },
  health_logs:   { sheet: 'Health_Logs',   required: ['day', 'metric', 'value'] }
};

// ------------------------------------------------------------------
// Entry points
// ------------------------------------------------------------------
function doGet(e) {
  return respond_(handleRequest_(parseGetRequest_(e)));
}

function doPost(e) {
  var body;
  try {
    body = JSON.parse(e.postData.contents);
  } catch (ex) {
    return respond_(errorEnvelope_('bad_request', 'JSON نامعتبر است'));
  }
  return respond_(handleRequest_(body));
}

function parseGetRequest_(e) {
  var p = (e && e.parameter) ? e.parameter : {};
  var req = {};
  ['action', 'accessToken', 'deviceId', 'requestId', 'timestamp'].forEach(function (k) {
    if (p[k] !== undefined) req[k] = p[k];
  });
  if (p.schemaVersion !== undefined) req.schemaVersion = Number(p.schemaVersion);
  if (p.payload !== undefined) {
    try {
      req.payload = JSON.parse(p.payload);
    } catch (ex) {
      req.payload = {};
    }
  } else {
    req.payload = {};
  }
  return req;
}

function respond_(envelope) {
  return ContentService.createTextOutput(JSON.stringify(envelope))
    .setMimeType(ContentService.MimeType.JSON);
}

function errorEnvelope_(code, message) {
  return {
    success: false,
    data: null,
    error: { code: code, message: message },
    serverTimestamp: new Date().toISOString(),
    schemaVersion: SCHEMA_VERSION
  };
}

function okEnvelope_(data) {
  return {
    success: true,
    data: data,
    error: null,
    serverTimestamp: new Date().toISOString(),
    schemaVersion: SCHEMA_VERSION
  };
}

// ------------------------------------------------------------------
// Request pipeline
// ------------------------------------------------------------------
function handleRequest_(req) {
  if (!req || typeof req !== 'object') {
    return errorEnvelope_('bad_request', 'درخواست نامعتبر است');
  }
  if (!req.action || typeof req.action !== 'string') {
    return errorEnvelope_('bad_request', 'action الزامی است');
  }
  if (Number(req.schemaVersion || 0) !== SCHEMA_VERSION) {
    return errorEnvelope_('schema_mismatch',
      'نسخه کلاینت (' + req.schemaVersion + ') با نسخه سرور (' +
      SCHEMA_VERSION + ') یکسان نیست؛ برنامه را به‌روز کنید.');
  }
  if (!req.requestId || typeof req.requestId !== 'string') {
    return errorEnvelope_('bad_request', 'requestId الزامی است');
  }

  // Idempotency: identical request ids replay the cached response.
  try {
    var cached = CacheService.getScriptCache().get('idem:' + req.requestId);
    if (cached) return JSON.parse(cached);
  } catch (ex) { /* cache unavailable — continue */ }

  var envelope;
  try {
    envelope = route_(req);
  } catch (ex) {
    if (ex && ex.isApiError) {
      envelope = errorEnvelope_(ex.code, ex.message);
    } else {
      envelope = errorEnvelope_('server_error',
        'خطای داخلی سرور: ' + (ex && ex.message ? ex.message : ex));
    }
  }

  if (envelope.success) {
    try {
      CacheService.getScriptCache().put(
        'idem:' + req.requestId, JSON.stringify(envelope), IDEMPOTENCY_TTL_SEC);
    } catch (ex) { /* ignore */ }
  }
  return envelope;
}

function route_(req) {
  var action = req.action;
  var payload = (req.payload && typeof req.payload === 'object') ? req.payload : {};
  var ctx = {
    action: action,
    payload: payload,
    deviceId: String(req.deviceId || ''),
    requestId: req.requestId,
    accessToken: String(req.accessToken || '')
  };

  // Public actions run without authentication.
  if (action === 'ping') return okEnvelope_(action_ping(ctx));
  if (action === 'login') return okEnvelope_(action_login(ctx));
  if (action === 'refresh') return okEnvelope_(action_refresh(ctx));

  rateLimit_(ctx.accessToken || ctx.deviceId || 'anon');

  var auth = authenticate_(ctx.accessToken, ctx.deviceId);
  ctx.userId = auth.userId;
  ctx.user = auth.user;

  switch (action) {
    case 'logout':            return okEnvelope_(action_logout(ctx));
    case 'register_device':   return okEnvelope_(action_register_device(ctx));
    case 'pull':              return okEnvelope_(action_pull(ctx));
    case 'push':              return okEnvelope_(action_push(ctx));
    case 'get':               return okEnvelope_(action_get(ctx));
    case 'query':             return okEnvelope_(action_query(ctx));
    case 'delete':            return okEnvelope_(action_delete(ctx));
    default:
      fail('unknown_action', 'نام action نامعتبر است: ' + action);
  }
}

// ------------------------------------------------------------------
// Rate limiting (best effort, per minute)
// ------------------------------------------------------------------
function rateLimit_(tokenKey) {
  var key = 'rl:' + String(tokenKey).slice(0, 64);
  try {
    var cache = CacheService.getScriptCache();
    var raw = cache.get(key);
    var count = raw ? parseInt(raw, 10) : 0;
    if (isNaN(count)) count = 0;
    if (count >= RATE_LIMIT_PER_MIN) {
      fail('rate_limited', 'تعداد درخواست‌ها بیش از حد مجاز است؛ یک دقیقه بعد دوباره تلاش کنید');
    }
    cache.put(key, String(count + 1), 60);
  } catch (ex) {
    if (ex && ex.isApiError) throw ex;
    // Cache unavailable — do not block the user.
  }
}

// ------------------------------------------------------------------
// Passwords & tokens
// ------------------------------------------------------------------
function pepper_() {
  var props = PropertiesService.getScriptProperties();
  var p = props.getProperty('PEPPER');
  if (!p) {
    p = Utilities.getUuid() + Utilities.getUuid();
    props.setProperty('PEPPER', p);
  }
  return p;
}

function sha256_(text) {
  var bytes = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, text,
    Utilities.Charset.UTF_8);
  return Utilities.base64Encode(bytes);
}

function hashPassword_(password, salt) {
  return sha256_(pepper_() + '|' + salt + '|' + String(password));
}

function newToken_() {
  var raw = Utilities.getUuid().replace(/-/g, '') +
            Utilities.getUuid().replace(/-/g, '');
  return { raw: raw, hash: sha256_(pepper_() + '|token|' + raw) };
}

function constantTimeEquals_(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string') return false;
  if (a.length !== b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

// ------------------------------------------------------------------
// Authentication
// ------------------------------------------------------------------
function authenticate_(accessToken, deviceId) {
  if (!accessToken) fail('unauthorized', 'توکن دسترسی ارسال نشده است');

  var table = readTable_('Tokens');
  var now = new Date().toISOString();
  var hash = sha256_(pepper_() + '|token|' + accessToken);
  var row = null;
  for (var i = 0; i < table.rows.length; i++) {
    var r = table.rows[i];
    if (r.type !== 'access') continue;
    if (constantTimeEquals_(String(r.token_hash), hash)) { row = r; break; }
  }
  if (!row) fail('unauthorized', 'توکن دسترسی نامعتبر است');
  if (row.revoked === true || row.revoked === 'true' || row.revoked === 1) {
    fail('unauthorized', 'توکن باطل شده است؛ دوباره وارد شوید');
  }
  if (String(row.expires_at) <= now) fail('token_expired', 'توکن منقضی شده است');

  if (deviceId && row.device_id && String(row.device_id) !== deviceId) {
    fail('device_mismatch', 'توکن برای این دستگاه صادر نشده است');
  }

  var users = readTable_('Users');
  var user = null;
  for (var j = 0; j < users.rows.length; j++) {
    if (String(users.rows[j].user_id) === String(row.user_id)) {
      user = users.rows[j];
      break;
    }
  }
  if (!user) fail('unauthorized', 'کاربر یافت نشد');
  if (user.deleted === true || user.deleted === 'true') {
    fail('unauthorized', 'حساب غیرفعال شده است');
  }

  // Best-effort last-seen bookkeeping (no lock needed for a single cell).
  try {
    var ss = spreadsheet_();
    var tokSheet = ss.getSheetByName('Tokens');
    tokSheet.getRange(row.__row, table.header.indexOf('last_used_at') + 1)
      .setValue(now);
  } catch (ex) { /* ignore */ }

  return {
    userId: String(row.user_id),
    user: {
      userId: String(user.user_id),
      username: String(user.username),
      displayName: String(user.display_name || user.username),
      role: String(user.role || 'owner')
    }
  };
}

function action_login(ctx) {
  var username = String(ctx.payload.username || '').trim();
  var password = String(ctx.payload.password || '');
  var deviceId = String(ctx.payload.deviceId || ctx.deviceId || '');
  var deviceName = String(ctx.payload.deviceName || 'Unknown device');
  var platform = String(ctx.payload.platform || 'unknown');

  if (!username) fail('validation', 'نام کاربری الزامی است');
  if (!password) fail('validation', 'رمز عبور الزامی است');
  if (!deviceId) fail('validation', 'deviceId الزامی است');

  var users = readTable_('Users');
  var user = null;
  var lower = username.toLowerCase();
  for (var i = 0; i < users.rows.length; i++) {
    if (String(users.rows[i].username_lower) === lower) {
      user = users.rows[i];
      break;
    }
  }
  if (!user || user.deleted === true || user.deleted === 'true') {
    // Same message for unknown user and wrong password.
    fail('invalid_credentials', 'نام کاربری یا رمز عبور نادرست است');
  }
  var expected = String(user.password_hash);
  var actual = hashPassword_(password, String(user.salt));
  if (!constantTimeEquals_(expected, actual)) {
    fail('invalid_credentials', 'نام کاربری یا رمز عبور نادرست است');
  }

  var issued = issueTokens_(String(user.user_id), deviceId);

  // Register / refresh the device record.
  upsertDevice_(String(user.user_id), deviceId, deviceName, platform);

  logActivity_(String(user.user_id), 'login', '', '', platform);

  return {
    accessToken: issued.access.raw,
    refreshToken: issued.refresh.raw,
    expiresIn: ACCESS_TTL_SEC,
    refreshExpiresIn: REFRESH_TTL_SEC,
    user: {
      userId: String(user.user_id),
      username: String(user.username),
      displayName: String(user.display_name || user.username),
      role: String(user.role || 'owner')
    },
    deviceId: deviceId
  };
}

function issueTokens_(userId, deviceId) {
  var access = newToken_();
  var refresh = newToken_();
  var now = Date.now();

  var rows = [
    [uid_(), userId, deviceId, 'access', access.hash,
     new Date(now + ACCESS_TTL_SEC * 1000).toISOString(), false,
     new Date(now).toISOString(), ''],
    [uid_(), userId, deviceId, 'refresh', refresh.hash,
     new Date(now + REFRESH_TTL_SEC * 1000).toISOString(), false,
     new Date(now).toISOString(), '']
  ];
  appendRows_('Tokens', rows);
  purgeExpiredTokens_();
  return { access: access, refresh: refresh };
}

function action_refresh(ctx) {
  var raw = String(ctx.payload.refreshToken || '');
  var deviceId = String(ctx.payload.deviceId || ctx.deviceId || '');
  if (!raw) fail('validation', 'refreshToken الزامی است');

  var table = readTable_('Tokens');
  var hash = sha256_(pepper_() + '|token|' + raw);
  var now = new Date().toISOString();
  var row = null;
  for (var i = 0; i < table.rows.length; i++) {
    var r = table.rows[i];
    if (r.type !== 'refresh') continue;
    if (constantTimeEquals_(String(r.token_hash), hash)) { row = r; break; }
  }
  if (!row) fail('unauthorized', 'توکن بازیابی نامعتبر است');
  if (row.revoked === true || row.revoked === 'true') {
    fail('unauthorized', 'توکن بازیابی باطل شده است');
  }
  if (String(row.expires_at) <= now) fail('token_expired', 'توکن بازیابی منقضی شده است');

  var userId = String(row.user_id);
  var tokenDevice = String(row.device_id || deviceId);

  // Rotate: revoke the used refresh token, issue a fresh pair.
  revokeTokenRow_(table, row);

  var issued = issueTokens_(userId, tokenDevice);
  upsertDevice_(userId, tokenDevice, '', '');
  return {
    accessToken: issued.access.raw,
    refreshToken: issued.refresh.raw,
    expiresIn: ACCESS_TTL_SEC,
    refreshExpiresIn: REFRESH_TTL_SEC
  };
}

function action_logout(ctx) {
  var raw = String(ctx.payload.refreshToken || '');
  var table = readTable_('Tokens');
  var revoked = 0;

  if (raw) {
    var hash = sha256_(pepper_() + '|token|' + raw);
    for (var i = 0; i < table.rows.length; i++) {
      if (constantTimeEquals_(String(table.rows[i].token_hash), hash)) {
        revokeTokenRow_(table, table.rows[i]);
        revoked++;
      }
    }
  }
  // Also revoke every token of this device for this user.
  for (var j = 0; j < table.rows.length; j++) {
    var r = table.rows[j];
    if (String(r.user_id) === ctx.userId &&
        String(r.device_id || '') === ctx.deviceId && r.revoked !== true) {
      revokeTokenRow_(table, r);
      revoked++;
    }
  }
  logActivity_(ctx.userId, 'logout', '', '', ctx.deviceId);
  return { revoked: revoked };
}

function revokeTokenRow_(table, row) {
  writeCell_(table, row, 'revoked', true);
}

// ------------------------------------------------------------------
// Devices
// ------------------------------------------------------------------
function upsertDevice_(userId, deviceId, deviceName, platform) {
  if (!deviceId) return;
  var table = readTable_('Devices');
  var now = new Date().toISOString();
  var existing = null;
  for (var i = 0; i < table.rows.length; i++) {
    if (String(table.rows[i].device_id) === deviceId) { existing = table.rows[i]; break; }
  }
  if (existing) {
    if (deviceName) writeCell_(table, existing, 'device_name', deviceName);
    if (platform) writeCell_(table, existing, 'platform', platform);
    writeCell_(table, existing, 'user_id', userId);
    writeCell_(table, existing, 'last_seen_at', now);
    return;
  }
  appendRows_('Devices', [[
    deviceId, userId, deviceName || 'Unknown device', platform || 'unknown',
    now, now, now, 1, false
  ]]);
}

function action_register_device(ctx) {
  var deviceId = String(ctx.payload.deviceId || ctx.deviceId);
  var deviceName = String(ctx.payload.deviceName || 'Unknown device');
  var platform = String(ctx.payload.platform || 'unknown');
  upsertDevice_(ctx.userId, deviceId, deviceName, platform);
  return { deviceId: deviceId, registered: true };
}

// ------------------------------------------------------------------
// Sync — pull
// ------------------------------------------------------------------
function action_pull(ctx) {
  var entities = ctx.payload.entities;
  if (!entities || !(entities instanceof Array) || entities.length === 0) {
    fail('validation', 'payload.entities باید آرایه‌ای غیرخالی باشد');
  }
  var since = String(ctx.payload.since || '');
  var limit = Number(ctx.payload.limit || PULL_DEFAULT_LIMIT);
  if (isNaN(limit) || limit < 1) limit = PULL_DEFAULT_LIMIT;
  limit = Math.min(limit, PULL_MAX_LIMIT);

  var changes = {};
  var total = 0;

  for (var i = 0; i < entities.length && total < limit; i++) {
    var name = String(entities[i]);
    var def = ENTITIES[name];
    if (!def) continue; // unknown entity is ignored, not an error
    var table = readTable_(def.sheet);
    var rows = [];
    for (var j = 0; j < table.rows.length && total < limit; j++) {
      var r = table.rows[j];
      if (String(r.user_id) !== ctx.userId) continue;
      var updatedAt = String(r.updated_at || '');
      if (since && !(updatedAt > since)) continue;
      rows.push(publicRow_(def.sheet, r, table.header));
      total++;
    }
    if (rows.length) changes[name] = rows;
  }

  logSync_(ctx.userId, ctx.deviceId, 'pull', Object.keys(changes).join(','), total, 'ok');

  return {
    changes: changes,
    serverTimestamp: new Date().toISOString(),
    count: total,
    hasMore: total >= limit
  };
}

/** Strips server-internal columns before sending a row to a client. */
function publicRow_(sheetName, row, header) {
  var out = {};
  for (var i = 0; i < header.length; i++) {
    var col = header[i];
    if (col === 'user_id' || col === 'username_lower' ||
        col === 'password_hash' || col === 'salt' ||
        col === 'token_hash' || col === '__row') {
      continue;
    }
    out[col] = row[col];
  }
  // Booleans/numbers round-trip as-is; Sheets may hand back strings.
  return out;
}

// ------------------------------------------------------------------
// Sync — push
// ------------------------------------------------------------------
function action_push(ctx) {
  var entity = String(ctx.payload.entity || '');
  var def = ENTITIES[entity];
  if (!def) fail('validation', 'نام entity نامعتبر است: ' + entity);

  var ops = ctx.payload.operations;
  if (!ops || !(ops instanceof Array)) {
    fail('validation', 'payload.operations باید آرایه باشد');
  }
  if (ops.length === 0) return { applied: 0, rejected: [] };
  if (ops.length > PUSH_MAX_OPS) {
    fail('validation', 'حداکثر ' + PUSH_MAX_OPS + ' عملیات در هر درخواست مجاز است');
  }

  var lock = LockService.getScriptLock();
  var gotLock = false;
  try {
    lock.waitLock(20000);
    gotLock = true;

    var table = readTable_(def.sheet);
    var byId = {};
    for (var i = 0; i < table.rows.length; i++) {
      byId[String(table.rows[i].id)] = table.rows[i];
    }

    var applied = 0;
    var rejected = [];
    var now = new Date().toISOString();
    var dirty = false;

    for (var k = 0; k < ops.length; k++) {
      var op = ops[k] || {};
      var kind = String(op.op || '');
      var payload = (op.payload && typeof op.payload === 'object') ? op.payload : {};
      var id = String(op.entityId || payload.id || '');

      try {
        if (kind !== 'upsert' && kind !== 'delete') {
          fail('validation', 'op نامعتبر است: ' + kind);
        }
        if (!id) fail('validation', 'entityId الزامی است');
        if (id.length > 128) fail('validation', 'entityId بیش از حد طولانی است');

        var existing = byId[id];

        if (kind === 'delete') {
          if (existing) {
            var delVersion = Math.max(num_(existing.version), num_(payload.version)) + 1;
            writeCells_(table, existing, {
              'deleted': true,
              'updated_at': now,
              'version': delVersion
            });
          } else {
            // Tombstone so the delete propagates to other devices.
            var tomb = buildRow_(def.sheet, table.header, ctx.userId, id, payload, now);
            tomb['deleted'] = true;
            tomb['version'] = Math.max(1, num_(payload.version)) ;
            appendRows_(def.sheet, [rowToArray_(table.header, tomb)]);
            byId[id] = tomb;
          }
          dirty = true;
          applied++;
          continue;
        }

        // upsert
        for (var q = 0; q < def.required.length; q++) {
          var key = def.required[q];
          if (payload[key] === undefined || payload[key] === null ||
              String(payload[key]).length === 0) {
            fail('validation', 'فیلد «' + key + '» برای ' + entity + ' الزامی است');
          }
        }

        var newVersion = Math.max(num_(existing && existing.version),
                                  num_(payload.version), 0) + 1;

        if (existing) {
          var updates = {};
          for (var c = 0; c < table.header.length; c++) {
            var col = table.header[c];
            if (col === 'id' || col === 'user_id' || col === 'created_at') continue;
            if (payload[col] !== undefined) updates[col] = payload[col];
          }
          updates['updated_at'] = payload.updated_at || now;
          updates['version'] = newVersion;
          updates['deleted'] = toBool_(payload.deleted, false);
          writeCells_(table, existing, updates);
          byId[id] = mergeInto_(existing, updates);
        } else {
          var fresh = buildRow_(def.sheet, table.header, ctx.userId, id, payload, now);
          fresh['created_at'] = payload.created_at || now;
          fresh['updated_at'] = payload.updated_at || now;
          fresh['version'] = newVersion;
          fresh['deleted'] = toBool_(payload.deleted, false);
          appendRows_(def.sheet, [rowToArray_(table.header, fresh)]);
          byId[id] = fresh;
        }
        dirty = true;
        applied++;
      } catch (itemError) {
        rejected.push({
          entityId: id,
          code: itemError && itemError.isApiError ? itemError.code : 'server_error',
          message: itemError && itemError.message ? itemError.message : String(itemError)
        });
      }
    }

    if (dirty) SpreadsheetApp.flush();
    logSync_(ctx.userId, ctx.deviceId, 'push', entity, applied,
             rejected.length ? ('rejected:' + rejected.length) : 'ok');

    // Per-item rejections are reported, never escalated: valid rows in the
    // same batch must still land.
    return { applied: applied, rejected: rejected, serverTimestamp: now };
  } finally {
    if (gotLock) {
      try { lock.releaseLock(); } catch (ex) { /* ignore */ }
    }
  }
}

function buildRow_(sheetName, header, userId, id, payload, now) {
  var row = {};
  for (var i = 0; i < header.length; i++) {
    var col = header[i];
    if (col === 'id') row[col] = id;
    else if (col === 'user_id') row[col] = userId;
    else if (col === 'created_at') row[col] = payload.created_at || now;
    else if (col === 'updated_at') row[col] = payload.updated_at || now;
    else if (col === 'version') row[col] = num_(payload.version) || 1;
    else if (col === 'deleted') row[col] = toBool_(payload.deleted, false);
    else if (payload[col] !== undefined) row[col] = payload[col];
    else row[col] = defaultForColumn_(col);
  }
  return row;
}

function defaultForColumn_(col) {
  if (col === 'priority') return 1;
  if (col === 'progress') return 0;
  if (col === 'pinned' || col === 'all_day') return false;
  if (col === 'amount' || col === 'budget' || col === 'opening_balance') return 0;
  if (col === 'status') return 'active';
  return '';
}

function rowToArray_(header, row) {
  var out = [];
  for (var i = 0; i < header.length; i++) out.push(row[header[i]]);
  return out;
}

function mergeInto_(target, updates) {
  var copy = {};
  for (var k in target) if (Object.prototype.hasOwnProperty.call(target, k)) copy[k] = target[k];
  for (var u in updates) if (Object.prototype.hasOwnProperty.call(updates, u)) copy[u] = updates[u];
  return copy;
}

// ------------------------------------------------------------------
// Single-row read / query / delete
// ------------------------------------------------------------------
function action_get(ctx) {
  var entity = String(ctx.payload.entity || '');
  var def = ENTITIES[entity];
  if (!def) fail('validation', 'نام entity نامعتبر است: ' + entity);
  var id = String(ctx.payload.id || '');
  if (!id) fail('validation', 'id الزامی است');

  var table = readTable_(def.sheet);
  for (var i = 0; i < table.rows.length; i++) {
    var r = table.rows[i];
    if (String(r.id) === id && String(r.user_id) === ctx.userId) {
      return { row: publicRow_(def.sheet, r, table.header) };
    }
  }
  fail('not_found', 'رکورد یافت نشد');
}

function action_query(ctx) {
  var entity = String(ctx.payload.entity || '');
  var def = ENTITIES[entity];
  if (!def) fail('validation', 'نام entity نامعتبر است: ' + entity);

  var table = readTable_(def.sheet);
  var where = (ctx.payload.where && typeof ctx.payload.where === 'object')
    ? ctx.payload.where : {};
  var limit = Math.min(Number(ctx.payload.limit || 500) || 500, PULL_MAX_LIMIT);
  var orderBy = String(ctx.payload.orderBy || 'updated_at');
  var descending = ctx.payload.descending !== false;

  var rows = [];
  for (var i = 0; i < table.rows.length; i++) {
    var r = table.rows[i];
    if (String(r.user_id) !== ctx.userId) continue;
    var matches = true;
    for (var key in where) {
      if (!Object.prototype.hasOwnProperty.call(where, key)) continue;
      if (String(r[key]) !== String(where[key])) { matches = false; break; }
    }
    if (matches) rows.push(publicRow_(def.sheet, r, table.header));
  }

  rows.sort(function (a, b) {
    var av = String(a[orderBy] || '');
    var bv = String(b[orderBy] || '');
    var cmp = av < bv ? -1 : (av > bv ? 1 : 0);
    return descending ? -cmp : cmp;
  });
  if (rows.length > limit) rows = rows.slice(0, limit);
  return { rows: rows, count: rows.length };
}

function action_delete(ctx) {
  var entity = String(ctx.payload.entity || '');
  var def = ENTITIES[entity];
  if (!def) fail('validation', 'نام entity نامعتبر است: ' + entity);
  var id = String(ctx.payload.id || '');
  if (!id) fail('validation', 'id الزامی است');

  var lock = LockService.getScriptLock();
  var got = false;
  try {
    lock.waitLock(20000);
    got = true;
    var table = readTable_(def.sheet);
    for (var i = 0; i < table.rows.length; i++) {
      var r = table.rows[i];
      if (String(r.id) === id && String(r.user_id) === ctx.userId) {
        writeCells_(table, r, {
          'deleted': true,
          'updated_at': new Date().toISOString(),
          'version': num_(r.version) + 1
        });
        SpreadsheetApp.flush();
        return { deleted: true, id: id };
      }
    }
    fail('not_found', 'رکورد یافت نشد');
  } finally {
    if (got) { try { lock.releaseLock(); } catch (ex) {} }
  }
}

// ------------------------------------------------------------------
// Sheet plumbing
// ------------------------------------------------------------------
function spreadsheet_() {
  var props = PropertiesService.getScriptProperties();
  var id = props.getProperty('SPREADSHEET_ID');
  if (id) {
    try {
      return SpreadsheetApp.openById(id);
    } catch (ex) {
      fail('server_misconfigured', 'گوگل‌شیت پیدا نشد؛ setup() را دوباره اجرا کنید');
    }
  }
  // Fall back to the bound spreadsheet (if the script is container-bound).
  try {
    var active = SpreadsheetApp.getActiveSpreadsheet();
    if (active) {
      props.setProperty('SPREADSHEET_ID', active.getId());
      return active;
    }
  } catch (ex) { /* ignore */ }
  fail('server_misconfigured', 'SPREADSHEET_ID تنظیم نشده است؛ setup() را اجرا کنید');
}

function readTable_(sheetName) {
  var ss = spreadsheet_();
  var sheet = ss.getSheetByName(sheetName);
  if (!sheet) {
    fail('server_misconfigured', 'شیت «' + sheetName + '» وجود ندارد؛ setup() را اجرا کنید');
  }
  var values = sheet.getDataRange().getValues();
  if (values.length === 0) {
    return { header: SHEET_DEFS[sheetName] || [], rows: [], sheet: sheet, name: sheetName };
  }
  var header = values[0];
  var rows = [];
  for (var i = 1; i < values.length; i++) {
    var obj = {};
    var empty = true;
    for (var j = 0; j < header.length; j++) {
      var v = values[i][j];
      if (v instanceof Date) v = v.toISOString();
      obj[header[j]] = v;
      if (v !== '' && v !== null && v !== undefined) empty = false;
    }
    if (empty) continue;
    obj.__row = i + 1;
    rows.push(obj);
  }
  return { header: header, rows: rows, sheet: sheet, name: sheetName };
}

function appendRows_(sheetName, rows) {
  if (!rows.length) return;
  var ss = spreadsheet_();
  var sheet = ss.getSheetByName(sheetName);
  if (!sheet) fail('server_misconfigured', 'شیت «' + sheetName + '» وجود ندارد');
  if (rows[0].length !== (SHEET_DEFS[sheetName] || []).length) {
    fail('server_misconfigured', 'ساختار شیت «' + sheetName + '» با کد یکسان نیست');
  }
  sheet.getRange(sheet.getLastRow() + 1, 1, rows.length, rows[0].length)
       .setValues(rows);
}

/** Writes several columns of one already-located row in a single call. */
function writeCells_(table, row, updates) {
  var sheet = table.sheet;
  if (!sheet || !row.__row) return;
  var values = [];
  for (var i = 0; i < table.header.length; i++) {
    var col = table.header[i];
    values.push(Object.prototype.hasOwnProperty.call(updates, col)
      ? updates[col] : row[col]);
  }
  sheet.getRange(row.__row, 1, 1, table.header.length).setValues([values]);
  for (var c in updates) {
    if (Object.prototype.hasOwnProperty.call(updates, c)) row[c] = updates[c];
  }
}

function writeCell_(table, row, col, value) {
  var updates = {};
  updates[col] = value;
  writeCells_(table, row, updates);
}

// ------------------------------------------------------------------
// Logging
// ------------------------------------------------------------------
function logActivity_(userId, action, entity, entityId, detail) {
  try {
    appendRows_('Activity_Log', [[
      uid_(), userId, action, entity || '', entityId || '',
      String(detail || '').slice(0, 500), new Date().toISOString()
    ]]);
  } catch (ex) { /* logging must never break a request */ }
}

function logSync_(userId, deviceId, action, entity, count, status) {
  try {
    appendRows_('Sync_Log', [[
      uid_(), userId, deviceId, action, entity || '', count, status,
      new Date().toISOString()
    ]]);
  } catch (ex) { /* ignore */ }
}

function purgeExpiredTokens_() {
  try {
    var table = readTable_('Tokens');
    var now = new Date().toISOString();
    var ss = spreadsheet_();
    var sheet = ss.getSheetByName('Tokens');
    // Mark expired tokens revoked (bottom-up so rows stay valid).
    var toUpdate = [];
    for (var i = 0; i < table.rows.length; i++) {
      var r = table.rows[i];
      if (String(r.expires_at) <= now &&
          (r.revoked !== true && r.revoked !== 'true')) {
        toUpdate.push(r);
      }
    }
    var revIdx = table.header.indexOf('revoked') + 1;
    for (var j = toUpdate.length - 1; j >= 0; j--) {
      sheet.getRange(toUpdate[j].__row, revIdx).setValue(true);
    }
  } catch (ex) { /* ignore */ }
}

// ------------------------------------------------------------------
// Small helpers
// ------------------------------------------------------------------
function uid_() {
  return Utilities.getUuid();
}

function num_(v) {
  var n = Number(v);
  return isNaN(n) ? 0 : n;
}

function toBool_(v, fallback) {
  if (v === true || v === 'true' || v === 1 || v === '1') return true;
  if (v === false || v === 'false' || v === 0 || v === '0') return false;
  return fallback;
}

// ==================================================================
// ONE-TIME SETUP (run from the Apps Script editor)
// ==================================================================

/** Creates the spreadsheet (if needed), every sheet and the pepper. */
function setup() {
  var props = PropertiesService.getScriptProperties();
  var ss;
  var id = props.getProperty('SPREADSHEET_ID');
  if (id) {
    try { ss = SpreadsheetApp.openById(id); } catch (ex) { ss = null; }
  }
  if (!ss) {
    ss = SpreadsheetApp.create('AMIR OS — Database');
    props.setProperty('SPREADSHEET_ID', ss.getId());
  }
  if (!props.getProperty('PEPPER')) {
    props.setProperty('PEPPER', Utilities.getUuid() + Utilities.getUuid());
  }

  Object.keys(SHEET_DEFS).forEach(function (name) {
    var sheet = ss.getSheetByName(name);
    if (!sheet) sheet = ss.insertSheet(name);
    var header = SHEET_DEFS[name];
    var current = sheet.getRange(1, 1, 1, header.length).getValues()[0];
    var empty = current.every(function (c) { return c === ''; });
    if (empty) {
      sheet.getRange(1, 1, 1, header.length).setValues([header]);
      sheet.getRange(1, 1, 1, header.length)
        .setFontWeight('bold')
        .setBackground('#0B0B0C')
        .setFontColor('#EDE9E3');
      sheet.setFrozenRows(1);
    }
  });

  var info = {
    spreadsheetId: ss.getId(),
    spreadsheetUrl: ss.getUrl(),
    sheets: Object.keys(SHEET_DEFS),
    schemaVersion: SCHEMA_VERSION
  };
  Logger.log(JSON.stringify(info, null, 2));
  return info;
}

/** Creates (or resets) a user. Run once: createUser('amir', 'secret', 'Amir') */
function createUser(username, password, displayName) {
  if (!username || !password) {
    throw new Error('Usage: createUser(username, password, displayName)');
  }
  var table = readTable_('Users');
  var lower = String(username).toLowerCase();
  for (var i = 0; i < table.rows.length; i++) {
    if (String(table.rows[i].username_lower) === lower) {
      throw new Error('کاربر «' + username + '» از قبل وجود دارد');
    }
  }
  var salt = Utilities.getUuid();
  var now = new Date().toISOString();
  appendRows_('Users', [[
    uid_(), String(username), lower, hashPassword_(password, salt), salt,
    String(displayName || username), 'owner', now, now, 1, false
  ]]);
  Logger.log('کاربر «' + username + '» ساخته شد.');
  return { username: username, created: true };
}

/** Diagnostic: lists usernames only (never hashes). */
function listUsers() {
  var table = readTable_('Users');
  return table.rows.map(function (r) {
    return {
      userId: String(r.user_id),
      username: String(r.username),
      displayName: String(r.display_name),
      role: String(r.role),
      createdAt: String(r.created_at)
    };
  });
}

/** Diagnostic: counts rows per sheet. */
function sheetStats() {
  var out = {};
  Object.keys(SHEET_DEFS).forEach(function (name) {
    try {
      var t = readTable_(name);
      out[name] = t.rows.length;
    } catch (ex) {
      out[name] = -1;
    }
  });
  return out;
}
