#pragma once
#include <cstdlib>
#include <string>
#include <string_view>
#include <utility>
#include <vector>
#include <windows.h>

inline std::wstring widen(std::string_view text) {
    if (text.empty()) return {};
    std::wstring made(MultiByteToWideChar(CP_UTF8, 0, text.data(), int(text.size()), nullptr, 0), L'\0');
    MultiByteToWideChar(CP_UTF8, 0, text.data(), int(text.size()), made.data(), int(made.size()));
    return made;
}

struct Json {
    enum class Type { Null, Bool, Number, String, Array, Object };
    Type type = Type::Null;
    double number = 0;
    std::wstring string;
    std::vector<Json> items;
    std::vector<std::pair<std::wstring, Json>> fields;

    const Json &operator[](std::wstring_view name) const {
        static const Json missing;
        for (const auto &[key, value] : fields)
            if (key == name) return value;
        return missing;
    }
    int integer() const { return int(number); }
    bool flag() const { return number != 0; }
    bool empty() const { return type == Type::Null; }

    static Json parse(std::string_view text) {
        const char *at = text.data(), *end = at + text.size();
        return read(at, end);
    }

    static bool member(const char *&at, const char *end, std::wstring_view name) {
        skip(at, end);
        if (at >= end || *at != '{') return false;
        at++;
        for (skip(at, end); at < end && *at != '}'; skip(at, end)) {
            const auto key = quoted(at, end);
            skip(at, end);
            if (key == name) return true;
            pass(at, end);
        }
        return false;
    }

    template <typename Body> static void each(const char *at, const char *end, Body &&body) {
        skip(at, end);
        if (at >= end || *at != '[') return;
        at++;
        for (skip(at, end); at < end && *at != ']'; skip(at, end)) body(read(at, end));
    }

    static size_t count(const char *at, const char *end) {
        size_t found = 0;
        skip(at, end);
        if (at >= end || *at != '[') return found;
        at++;
        for (skip(at, end); at < end && *at != ']'; skip(at, end), found++) pass(at, end);
        return found;
    }

    static Json value(const char *at, const char *end) { return read(at, end); }

private:
    static void skip(const char *&at, const char *end) {
        while (at < end && (*at == ' ' || *at == '\n' || *at == '\r' || *at == '\t' || *at == ',' || *at == ':')) at++;
    }

    static void passQuoted(const char *&at, const char *end) {
        for (at++; at < end && *at != '"'; at++)
            if (*at == '\\') at++;
        at++;
    }

    static void pass(const char *&at, const char *end) {
        int depth = 0;
        do {
            skip(at, end);
            if (at >= end) return;
            if (*at == '"') {
                passQuoted(at, end);
            } else if (*at == '[' || *at == '{') {
                depth++, at++;
            } else if (*at == ']' || *at == '}') {
                depth--, at++;
            } else {
                while (at < end && *at != ',' && *at != ']' && *at != '}') at++;
            }
        } while (depth > 0);
    }

    static std::wstring quoted(const char *&at, const char *end) {
        std::wstring made;
        const char *run = ++at;
        while (at < end && *at != '"') {
            if (*at != '\\') {
                at++;
                continue;
            }
            made += widen({ run, size_t(at - run) });
            const char letter = at[1];
            at += 2;
            if (letter == 'n') made += L'\n';
            else if (letter == 'r') made += L'\r';
            else if (letter == 't') made += L'\t';
            else if (letter == 'u') {
                const char digits[5] = { at[0], at[1], at[2], at[3], 0 };
                made += wchar_t(std::strtoul(digits, nullptr, 16));
                at += 4;
            } else made += wchar_t(letter);
            run = at;
        }
        made += widen({ run, size_t(at - run) });
        at++;
        return made;
    }

    static Json read(const char *&at, const char *end) {
        Json made;
        skip(at, end);
        if (at >= end) return made;
        if (*at == '"') {
            made.type = Type::String;
            made.string = quoted(at, end);
        } else if (*at == '[') {
            made.type = Type::Array;
            at++;
            for (skip(at, end); at < end && *at != ']'; skip(at, end)) made.items.push_back(read(at, end));
            at++;
        } else if (*at == '{') {
            made.type = Type::Object;
            at++;
            for (skip(at, end); at < end && *at != '}'; skip(at, end)) {
                auto name = quoted(at, end);
                auto value = read(at, end);
                made.fields.emplace_back(std::move(name), std::move(value));
            }
            at++;
        } else if (*at == 't' || *at == 'f') {
            made.type = Type::Bool;
            made.number = *at == 't';
            at += *at == 't' ? 4 : 5;
        } else if (*at == 'n') {
            at += 4;
        } else {
            made.type = Type::Number;
            char *after = nullptr;
            made.number = std::strtod(at, &after);
            at = after > at ? after : at + 1;
        }
        return made;
    }
};
