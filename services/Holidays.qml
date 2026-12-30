pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Public holidays of a country, from Nager.Date. Indonesia also has days off that the
// government adds around them, which only Google's public calendar knows. Both are asked
// when the calendar is opened, about once a month, and only get the country and the year.
Singleton {
    id: root

    property string here: "" // the country of the time zone, such as ID
    readonly property string chosen: Config.calendar.holidays
    readonly property string country: chosen === "auto" ? here : /^[A-Z]{2}$/.test(chosen) ? chosen : ""
    readonly property var countries: store.countries // { countryCode, name }
    property var asking: ({}) // what is on its way, or failed a moment ago: when
    // By date, each a list of { name, kind }. A kind is holiday, leave (a day off beside
    // one) or day (known, but not a day off for all).
    readonly property var byDate: {
        const days = {};
        for (const [key, year] of Object.entries(store.years))
            if (key.startsWith(country + "-") && country)
                for (const day of year.days)
                    (days[day.date] = days[day.date] ?? []).push(day);
        return days;
    }

    function nameOf(code: string): string {
        return countries.find(c => c.countryCode === code)?.name ?? code;
    }

    function daysOn(date: date): list<var> {
        return byDate[Qt.formatDate(date, "yyyy-MM-dd")] ?? [];
    }

    // The most telling kind of a day, or nothing.
    function kindOn(date: date): string {
        const kinds = daysOn(date).map(d => d.kind);
        return ["holiday", "leave", "day"].find(k => kinds.includes(k)) ?? "";
    }

    // The days of a month, those of one name together: { name, kind, dates }.
    function inMonth(year: int, month: int): list<var> {
        const start = Qt.formatDate(new Date(year, month, 1), "yyyy-MM-");
        const rows = [];
        for (const date of Object.keys(byDate).filter(d => d.startsWith(start)).sort())
            for (const day of byDate[date]) {
                const row = rows.find(r => r.name === day.name && r.kind === day.kind);
                if (row)
                    row.dates.push(Number(date.slice(8)));
                else
                    rows.push({ name: day.name, kind: day.kind, dates: [Number(date.slice(8))] });
            }
        return rows;
    }

    // The next day off after a date: { name, date }.
    function after(date: date): var {
        const from = Qt.formatDate(date, "yyyy-MM-dd");
        const next = Object.keys(byDate).filter(d => d > from && byDate[d].some(e => e.kind !== "day")).sort()[0];
        return next ? { date: new Date(next + "T12:00"), name: byDate[next].find(e => e.kind !== "day").name } : null;
    }

    function need(year: int): void {
        const key = `${country}-${year}`, now = Date.now();
        if (!country || now - (store.years[key]?.read ?? 0) < 30 * 86400000 || now - (asking[key] ?? 0) < 60000)
            return;
        asking[key] = now;
        const land = country;
        get(`https://date.nager.at/api/v3/PublicHolidays/${year}/${land}`, text => {
            let list = null;
            try {
                list = JSON.parse(text);
            } catch (error) {}
            if (!Array.isArray(list))
                return;
            const days = [];
            for (const h of list)
                if (/^\d{4}-\d\d-\d\d$/.test(h.date) && !days.some(d => d.date === h.date && d.name === h.localName))
                    days.push({ date: h.date, name: String(h.localName || h.name), kind: h.global && h.types.includes("Public") ? "holiday" : "day" });
            if (land !== "ID")
                keep(key, days, now);
            else
                get("https://calendar.google.com/calendar/ical/id.indonesian%23holiday%40group.v.calendar.google.com/public/basic.ics", ics => {
                    // Without it the rest is still right; it is asked again tomorrow.
                    keep(key, [...days, ...added(ics, year, days)], ics ? now : now - 29 * 86400000);
                });
        });
        if (countries.length === 0)
            listCountries();
    }

    // What Google's calendar has on days that are not public holidays already.
    function added(ics: string, year: int, days: var): var {
        const found = [];
        for (const event of ics.replace(/\r/g, "").replace(/\n /g, "").split("BEGIN:VEVENT").slice(1)) {
            const at = event.match(/DTSTART;VALUE=DATE:(\d{4})(\d\d)(\d\d)/), name = event.match(/SUMMARY:(.*)/)?.[1].replace(/\\/g, "");
            if (!at || !name || Number(at[1]) !== year)
                continue;
            const date = `${at[1]}-${at[2]}-${at[3]}`;
            if (days.some(d => d.date === date) || found.some(d => d.date === date))
                continue;
            const off = /DESCRIPTION:Hari libur nasional/.test(event);
            const bare = name.replace(/^(Cuti Bersama|Joint Holiday for|Joint Holiday after|Joint Holiday) */i, "").replace(/ *\(.*\)$/, "").replace("Good Friday", "Wafat Yesus Kristus");
            found.push({ date: date, name: off ? "Cuti Bersama " + bare : name, kind: off ? "leave" : "day" });
        }
        return found;
    }

    function keep(key: string, days: var, when: real): void {
        store.years = Object.assign({}, store.years, { [key]: { read: when, days: days } });
        file.writeAdapter();
    }

    function listCountries(): void {
        if (countries.length > 0 || Date.now() - (asking.countries ?? 0) < 60000)
            return;
        asking.countries = Date.now();
        get("https://date.nager.at/api/v3/AvailableCountries", text => {
            try {
                store.countries = JSON.parse(text).filter(c => /^[A-Z]{2}$/.test(c.countryCode));
                file.writeAdapter();
            } catch (error) {}
        });
    }

    // done() gets what was answered, or nothing.
    function get(url: string, done: var): void {
        const job = new XMLHttpRequest();
        job.onreadystatechange = () => {
            if (job.readyState === XMLHttpRequest.DONE)
                done(job.status === 200 ? job.responseText : "");
        };
        job.open("GET", url);
        job.send();
    }

    Process {
        running: true
        command: ["sh", "-c", 'z=$(readlink -f /etc/localtime); awk -F "\t" -v z="${z#*/zoneinfo/}" \'$3 == z { print $1; exit }\' /usr/share/zoneinfo/zone.tab']
        stdout: StdioCollector {
            onStreamFinished: root.here = text.trim()
        }
    }

    FileView {
        id: file

        path: Quickshell.statePath("holidays.json")
        blockLoading: true
        printErrors: false // missing until the first time

        JsonAdapter {
            id: store

            property var countries: []
            property var years: ({})
        }
    }
}
