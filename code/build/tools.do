*==============================================================================
* tools.do -- programs used by the build do-files (format conversion only)
*
* json_load using "<file>.json" [, keys(<names>)]
*   Replaces the data in memory with one observation per value in the file, in file order:
*     path   the keys and array positions that lead to the value, joined by "/";
*            array positions count from 0 (e.g. result/records/0/provincia)
*     type   s string, n number, b true or false, z null
*     value  the text of the value: strings without their escapes, numbers as written
*   keys() keeps only the values whose own key (the last part of path) is one of <names>.
* lines_write <strvar> using "<file>", header("<text>")
*   Writes the header and then the variable, one observation per line, each line ended by
*   CR LF (the line end of the CSV files made by Python's csv module).
* csvfield <strvar>, gen(<newvar>)
*   The text as Python's csv module writes it: quoted, inner quotes doubled, only if it holds a
*   comma, a quote or a line break.
* npround <var>, dec(#)
*   NumPy's round(x, #): rint(x * 10^#) / 10^#, halves to even.
* pyfloat <var>, gen(<newvar>) dec(#)
*   The text Python writes for a float rounded to # decimals: at most # decimals, trailing zeros
*   dropped, at least one decimal kept (0.4102, 249.174, 100.0).
* runsum <vars>, by(<groupvar>) prefix(<p>)
*   Running sums within groups in the current order of the data, added one observation at a
*   time in double precision (the order in which the Python code added them): <p><var>.
*==============================================================================

capture program drop json_load
program define json_load
    version 19
    syntax using/ [, Keys(string)]
    confirm file `"`using'"'
    clear
    mata: json_load(`"`using'"', tokens(st_local("keys")))
end

capture program drop lines_write
program define lines_write
    version 19
    syntax varname(string) using/, Header(string)
    mata: json_writelines(`"`using'"', st_local("header"), st_sdata(., "`varlist'"))
end

capture program drop csvfield
program define csvfield
    version 19
    syntax varname(string), gen(name)
    quietly gen strL `gen' = `varlist'
    quietly replace `gen' = char(34) + subinstr(`gen', char(34), char(34) + char(34), .) + char(34) ///
        if strpos(`gen', ",") | strpos(`gen', char(34)) | strpos(`gen', char(10)) | strpos(`gen', char(13))
    quietly compress `gen'
end

capture program drop npround
program define npround
    version 19
    syntax varname(numeric), dec(integer)
    local p = 10^`dec'
    tempvar y r
    quietly gen double `y' = `varlist' * `p'
    quietly gen double `r' = round(`y')
    quietly replace `r' = 2 * round(`y' / 2) if `y' - floor(`y') == 0.5
    quietly replace `varlist' = `r' / `p'
end

capture program drop pyfloat
program define pyfloat
    version 19
    syntax varname(numeric), gen(name) dec(integer)
    quietly gen str40 `gen' = strtrim(string(`varlist', "%30.`dec'f"))
    quietly replace `gen' = ustrregexrf(`gen', "0+$", "") if strpos(`gen', ".")
    quietly replace `gen' = `gen' + "0" if substr(`gen', -1, 1) == "."
    quietly replace `gen' = "" if missing(`varlist')
end

capture program drop runsum
program define runsum
    version 19
    syntax varlist(numeric), by(varname numeric) prefix(name)
    local out
    foreach v of local varlist {
        local out `out' `prefix'`v'
    }
    confirm new variable `out'
    mata: json_runsum(tokens("`varlist'"), "`by'", tokens("`out'"))
end

foreach f in json_read json_utf8 json_unescape json_path json_strvar json_window json_load json_writelines json_runsum {
    capture mata: mata drop `f'()
}

mata:
mata set matastrict off

// the whole file as one string of bytes
string scalar json_read(string scalar fn)
{
    real scalar fh, n, k
    string scalar s

    fh = fopen(fn, "r")
    fseek(fh, 0, 1)
    n = ftell(fh)
    fseek(fh, 0, -1)
    s = ""
    while (n > 0) {
        k = (n < 4000000 ? n : 4000000)
        s = s + fread(fh, k)
        n = n - k
    }
    fclose(fh)
    return(s)
}

// UTF-8 bytes of a Unicode code point
string scalar json_utf8(real scalar cp)
{
    real rowvector u

    if (cp < 128)        u = cp
    else if (cp < 2048)  u = (192 + floor(cp / 64), 128 + mod(cp, 64))
    else if (cp < 65536) u = (224 + floor(cp / 4096), 128 + mod(floor(cp / 64), 64), 128 + mod(cp, 64))
    else                 u = (240 + floor(cp / 262144), 128 + mod(floor(cp / 4096), 64), 128 + mod(floor(cp / 64), 64), 128 + mod(cp, 64))
    return(char(u))
}

// the text of a JSON string without its escapes (\" \\ \/ \b \f \n \r \t \uXXXX)
string scalar json_unescape(string scalar t)
{
    string scalar out, c, hex, bs
    real scalar i, n, k, cp, lo

    bs = char(92)
    hex = "0123456789abcdef"
    out = ""
    n = strlen(t)
    i = 1
    while (i <= n) {
        c = substr(t, i, 1)
        if (c != bs) {
            out = out + c
            i++
            continue
        }
        c = substr(t, i + 1, 1)
        if (c == "u") {
            cp = 0
            for (k = 1; k <= 4; k++) cp = 16 * cp + strpos(hex, strlower(substr(t, i + 1 + k, 1))) - 1
            i = i + 6
            // a surrogate pair: \uD8xx\uDCxx
            if (cp >= 55296 & cp <= 56319 & substr(t, i, 2) == bs + "u") {
                lo = 0
                for (k = 1; k <= 4; k++) lo = 16 * lo + strpos(hex, strlower(substr(t, i + 1 + k, 1))) - 1
                cp = 65536 + (cp - 55296) * 1024 + (lo - 56320)
                i = i + 6
            }
            out = out + json_utf8(cp)
            continue
        }
        if      (c == "n") out = out + char(10)
        else if (c == "t") out = out + char(9)
        else if (c == "r") out = out + char(13)
        else if (c == "b") out = out + char(8)
        else if (c == "f") out = out + char(12)
        else               out = out + c
        i = i + 2
    }
    return(out)
}

// the keys or positions of the open containers, joined by "/"
string scalar json_path(string colvector key, real scalar d)
{
    real scalar k
    string scalar p

    if (d < 1) return("")
    p = key[1]
    for (k = 2; k <= d; k++) p = p + "/" + key[k]
    return(p)
}

// a string variable just wide enough for x
void json_strvar(string scalar name, string colvector x)
{
    real scalar l

    l = max(strlen(x))
    if (l < 1) l = 1
    if (l <= 2045) (void) st_addvar("str" + strtrim(strofreal(l, "%15.0f")), name)
    else           (void) st_addvar("strL", name)
    st_sstore(., name, x)
}

// a header and then one line per element of L, each ended by CR LF
void json_writelines(string scalar fn, string scalar header, string colvector L)
{
    real scalar fh, i
    string scalar eol

    eol = char((13, 10))
    if (fileexists(fn)) unlink(fn)
    fh = fopen(fn, "w")
    fwrite(fh, header + eol)
    for (i = 1; i <= rows(L); i++) fwrite(fh, L[i] + eol)
    fclose(fh)
}

// running sums within groups, one observation at a time
void json_runsum(string rowvector v, string scalar g, string rowvector out)
{
    real matrix X, S
    real colvector G
    real scalar i

    X = st_data(., v)
    G = st_data(., g)
    S = X
    for (i = 2; i <= rows(X); i++) {
        if (G[i] == G[i - 1]) S[i, .] = S[i - 1, .] + X[i, .]
    }
    st_store(., st_addvar(J(1, cols(out), "double"), out), S)
}

// bytes base, base + 1, ... of s (at most CH of them) as numbers 0-255
real rowvector json_window(string scalar s, real scalar base, real scalar CH, real scalar n)
{
    real rowvector b
    real scalar want

    b = ascii(substr(s, base, CH))
    want = (n - base + 1 < CH ? n - base + 1 : CH)
    if (cols(b) != want) _error(3498, "json_load: ascii() did not return one code per byte")
    return(b)
}

void json_load(string scalar fn, string rowvector keep)
{
    string scalar s, tok
    real rowvector b
    string colvector P, T, V, key
    real colvector kind, idx
    real scalar n, i, j, d, m, cap, ch, wantkey, esc, base, nb, CH, all

    s = json_read(fn)
    n = strlen(s)
    all = (cols(keep) == 0)
    // the bytes, converted to numbers one window of CH bytes at a time
    CH = 1000000
    base = 1
    b = json_window(s, base, CH, n)
    nb = cols(b)
    cap = 262144
    P = J(cap, 1, "")
    T = J(cap, 1, "")
    V = J(cap, 1, "")
    m = 0
    key = J(64, 1, "")
    kind = J(64, 1, 0)
    idx = J(64, 1, 0)
    d = 0
    wantkey = 0
    i = 1
    while (i <= n) {
        if (i >= base + nb) {
            base = i
            b = json_window(s, base, CH, n)
            nb = cols(b)
        }
        ch = b[i - base + 1]
        // white space
        if (ch == 32 | ch == 10 | ch == 13 | ch == 9) {
            i++
            continue
        }
        // { or [ opens an object or an array
        if (ch == 123 | ch == 91) {
            d++
            if (d > rows(key)) {
                key = key \ J(64, 1, "")
                kind = kind \ J(64, 1, 0)
                idx = idx \ J(64, 1, 0)
            }
            kind[d] = (ch == 123 ? 1 : 2)
            idx[d] = 0
            key[d] = (ch == 123 ? "" : "0")
            wantkey = (ch == 123)
            i++
            continue
        }
        // } or ] closes it
        if (ch == 125 | ch == 93) {
            d--
            if (d < 0) _error(3498, "json_load: unbalanced brackets in " + fn)
            wantkey = 0
            i++
            continue
        }
        // , moves to the next member of an object or element of an array
        if (ch == 44) {
            if (kind[d] == 1) wantkey = 1
            else {
                idx[d] = idx[d] + 1
                key[d] = strtrim(strofreal(idx[d], "%15.0f"))
            }
            i++
            continue
        }
        // : separates a key from its value
        if (ch == 58) {
            wantkey = 0
            i++
            continue
        }
        // a string: a key, or a value
        if (ch == 34) {
            j = i + 1
            esc = 0
            while (1) {
                if (j > n) _error(3498, "json_load: unterminated string in " + fn)
                if (j >= base + nb) {
                    base = j
                    b = json_window(s, base, CH, n)
                    nb = cols(b)
                }
                ch = b[j - base + 1]
                if (ch == 34) break
                if (ch == 92) {
                    esc = 1
                    j = j + 2
                }
                else j++
            }
            tok = substr(s, i + 1, j - i - 1)
            if (esc) tok = json_unescape(tok)
            i = j + 1
            if (wantkey) {
                key[d] = tok
                continue
            }
            if (!all) {
                if (!anyof(keep, key[d])) continue
            }
            m++
            if (m > cap) {
                P = P \ J(cap, 1, "")
                T = T \ J(cap, 1, "")
                V = V \ J(cap, 1, "")
                cap = 2 * cap
            }
            P[m] = json_path(key, d)
            T[m] = "s"
            V[m] = tok
            continue
        }
        // a number, true, false or null: up to the next , } ] or white space
        j = i
        while (j <= n) {
            if (j >= base + nb) {
                base = j
                b = json_window(s, base, CH, n)
                nb = cols(b)
            }
            ch = b[j - base + 1]
            if (ch == 44 | ch == 125 | ch == 93 | ch == 32 | ch == 10 | ch == 13 | ch == 9) break
            j++
        }
        tok = substr(s, i, j - i)
        i = j
        if (!all) {
            if (!anyof(keep, key[d])) continue
        }
        m++
        if (m > cap) {
            P = P \ J(cap, 1, "")
            T = T \ J(cap, 1, "")
            V = V \ J(cap, 1, "")
            cap = 2 * cap
        }
        P[m] = json_path(key, d)
        T[m] = (tok == "null" ? "z" : ((tok == "true" | tok == "false") ? "b" : "n"))
        V[m] = tok
    }
    if (d != 0) _error(3498, "json_load: unbalanced brackets in " + fn)
    if (m == 0) return
    P = P[|1 \ m|]
    T = T[|1 \ m|]
    V = V[|1 \ m|]
    st_addobs(m)
    json_strvar("path", P)
    json_strvar("type", T)
    json_strvar("value", V)
}

end
