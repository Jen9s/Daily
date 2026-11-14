/* Weather: geolocation with a default city fallback, Open-Meteo fetch, 30-minute cache in store 'weatherCache'.
 * Exposes window.Daily.weather. Depends on Daily.store. */
(function () {
  'use strict';

  var root = (window.Daily = window.Daily || {});
  var API = 'https://api.open-meteo.com/v1/forecast';
  var CACHE_MS = 30 * 60 * 1000;
  var GEO_TIMEOUT_MS = 8000;
  var FETCH_TIMEOUT_MS = 10000;
  var DEFAULT_LOCATION = { lat: 55.75, lon: 37.62, fallback: true };

  var WX = {
    0: { emoji: '☀️', key: 'wx.clear' },
    1: { emoji: '🌤️', key: 'wx.mostlyClear' },
    2: { emoji: '⛅', key: 'wx.partlyCloudy' },
    3: { emoji: '☁️', key: 'wx.overcast' },
    45: { emoji: '🌫️', key: 'wx.fog' },
    48: { emoji: '🌫️', key: 'wx.fog' },
    51: { emoji: '🌦️', key: 'wx.drizzle' },
    53: { emoji: '🌦️', key: 'wx.drizzle' },
    55: { emoji: '🌦️', key: 'wx.drizzle' },
    56: { emoji: '🌧️', key: 'wx.freezingDrizzle' },
    57: { emoji: '🌧️', key: 'wx.freezingDrizzle' },
    61: { emoji: '🌧️', key: 'wx.rain' },
    63: { emoji: '🌧️', key: 'wx.rain' },
    65: { emoji: '🌧️', key: 'wx.rain' },
    66: { emoji: '🌧️', key: 'wx.freezingRain' },
    67: { emoji: '🌧️', key: 'wx.freezingRain' },
    71: { emoji: '❄️', key: 'wx.snow' },
    73: { emoji: '❄️', key: 'wx.snow' },
    75: { emoji: '❄️', key: 'wx.snow' },
    77: { emoji: '❄️', key: 'wx.snowGrains' },
    80: { emoji: '🌦️', key: 'wx.showers' },
    81: { emoji: '🌦️', key: 'wx.showers' },
    82: { emoji: '🌦️', key: 'wx.showers' },
    85: { emoji: '🌨️', key: 'wx.snowShowers' },
    86: { emoji: '🌨️', key: 'wx.snowShowers' },
    95: { emoji: '⛈️', key: 'wx.thunderstorm' },
    96: { emoji: '⛈️', key: 'wx.thunderHail' },
    99: { emoji: '⛈️', key: 'wx.thunderHail' }
  };

  /* WMO weather code -> {emoji, key} where key is an i18n key ('wx.*'). */
  function describeCode(code) {
    var unknown = { emoji: '❔', key: 'wx.unknown' };
    if (code === null || code === undefined || code === '') return unknown;
    var n = Number(code);
    if (!isFinite(n)) return unknown;
    var entry = WX[n];
    return entry ? { emoji: entry.emoji, key: entry.key } : unknown;
  }

  function round4(n) {
    return Math.round(n * 10000) / 10000;
  }

  /* Resolves to {lat, lon, fallback}. Never rejects. */
  function getLocation() {
    return new Promise(function (resolve) {
      var settled = false;
      var timer = null;

      function done(loc) {
        if (settled) return;
        settled = true;
        if (timer) clearTimeout(timer);
        resolve(loc);
      }

      function fallback() {
        done(Object.assign({}, DEFAULT_LOCATION));
      }

      if (!navigator.geolocation) {
        fallback();
        return;
      }

      // Safety net in case the browser never calls back.
      timer = setTimeout(fallback, GEO_TIMEOUT_MS + 500);

      try {
        navigator.geolocation.getCurrentPosition(
          function (pos) {
            done({
              lat: round4(pos.coords.latitude),
              lon: round4(pos.coords.longitude),
              fallback: false
            });
          },
          function () {
            fallback();
          },
          { timeout: GEO_TIMEOUT_MS, maximumAge: CACHE_MS, enableHighAccuracy: false }
        );
      } catch (e) {
        fallback();
      }
    });
  }

  function num(v) {
    return typeof v === 'number' && isFinite(v) ? v : null;
  }

  /* Open-Meteo JSON -> {current: {temp, code, wind}, daily: [{date, code, max, min}]} */
  function normalize(json) {
    var cur = json.current || {};
    var day = json.daily || {};
    var times = day.time || [];
    if (num(cur.temperature_2m) === null) {
      throw new Error('Unexpected forecast payload');
    }
    var daily = times.map(function (date, i) {
      return {
        date: date,
        code: num((day.weather_code || [])[i]),
        max: num((day.temperature_2m_max || [])[i]),
        min: num((day.temperature_2m_min || [])[i])
      };
    });
    return {
      current: {
        temp: num(cur.temperature_2m),
        code: num(cur.weather_code),
        wind: num(cur.wind_speed_10m)
      },
      daily: daily
    };
  }

  function fetchForecast(loc) {
    if (typeof fetch !== 'function') {
      return Promise.reject(new Error('fetch unavailable'));
    }
    var url =
      API +
      '?latitude=' + loc.lat +
      '&longitude=' + loc.lon +
      '&current=temperature_2m,weather_code,wind_speed_10m' +
      '&daily=weather_code,temperature_2m_max,temperature_2m_min' +
      '&timezone=auto&forecast_days=5';
    var ctrl = typeof AbortController === 'function' ? new AbortController() : null;
    var timer = null;
    var timeout = new Promise(function (_, reject) {
      timer = setTimeout(function () {
        if (ctrl) {
          try {
            ctrl.abort();
          } catch (e) {
            /* ignore */
          }
        }
        reject(new Error('timeout'));
      }, FETCH_TIMEOUT_MS);
    });
    var req = fetch(url, ctrl ? { signal: ctrl.signal } : undefined)
      .then(function (res) {
        if (!res.ok) throw new Error('HTTP ' + res.status);
        return res.json();
      })
      .then(normalize);
    return Promise.race([req, timeout]).then(
      function (v) {
        clearTimeout(timer);
        return v;
      },
      function (err) {
        clearTimeout(timer);
        throw err;
      }
    );
  }

  function cachedEntry() {
    var list = root.store.list('weatherCache');
    return list.length ? list[0] : null;
  }

  function isFresh(entry) {
    if (!entry || !entry.fetchedAt) return false;
    var t = Date.parse(entry.fetchedAt);
    return !isNaN(t) && Date.now() - t < CACHE_MS;
  }

  function toOk(entry, offline) {
    return {
      ok: true,
      data: entry.data,
      fetchedAt: entry.fetchedAt,
      fallback: !!entry.fallback,
      offline: !!offline
    };
  }

  var inFlight = null;
  var requestSeq = 0;

  /* get({force}) -> Promise of {ok:true, data, fetchedAt, fallback, offline} or {ok:false, fallback}.
   * Reuses the cache if it is under 30 minutes old, unless force is true. */
  function get(options) {
    var force = !!(options && options.force);
    var c = cachedEntry();
    // A fresh cache for a real location is always reused. A fresh cache that came from
    // the fallback location is reused only if geolocation still cannot be obtained.
    if (!force && isFresh(c) && !c.fallback) return Promise.resolve(toOk(c, false));
    if (!force && inFlight) return inFlight;

    var req = ++requestSeq;
    var settle = function () {
      if (req === requestSeq) inFlight = null;
    };

    var p = getLocation()
      .then(function (loc) {
        if (!force && isFresh(c) && loc.fallback) return toOk(c, false);
        return fetchForecast(loc).then(
          function (data) {
            var patch = {
              fetchedAt: new Date().toISOString(),
              lat: loc.lat,
              lon: loc.lon,
              fallback: !!loc.fallback,
              data: data
            };
            var entry = cachedEntry();
            if (entry) {
              root.store.update('weatherCache', entry.id, patch);
            } else {
              root.store.add('weatherCache', patch);
            }
            return toOk(cachedEntry(), false);
          },
          function () {
            var stale = cachedEntry();
            if (stale && stale.data) return toOk(stale, true);
            return { ok: false, fallback: !!loc.fallback };
          }
        );
      })
      .then(
        function (res) {
          settle();
          return res;
        },
        function () {
          settle();
          return { ok: false, fallback: false };
        }
      );
    inFlight = p;
    return p;
  }

  root.weather = {
    CACHE_MS: CACHE_MS,
    DEFAULT_LOCATION: DEFAULT_LOCATION,
    describeCode: describeCode,
    getLocation: getLocation,
    get: get
  };
})();
