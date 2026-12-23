function download_m3u8 --description 'Fetch an M3U8 playlist and pass it to yt-dlp'
    # Hardcoded environment parameters
    set -l COOKIE_PATH "/home/martinko/.config/zen/s0b219it.Default (release)"
    set -l USER_AGENT "Mozilla/5.0 (X11; Linux x86_64; rv:158.0) Gecko/20100101 Firefox/158.0"
    set -l REFERER "https://megaplay.buzz"
    set -l TEMP_PLAYLIST "stream_input.m3u8"

    if test (count $argv) -eq 0; or test -z "$argv[1]"
        echo "❌ Error: Please provide an M3U8 streaming URL."
        echo "Usage: download_m3u8 'https://...'"
        return 1
    end

    set -l TARGET_URL "$argv[1]"

    echo "⏳ Fetching playlist safely..."

    curl -s "$TARGET_URL" \
        --compressed \
        -H "User-Agent: $USER_AGENT" \
        -H "Accept: */*" \
        -H "Accept-Language: en-US,en;q=0.9" \
        -H "Accept-Encoding: gzip, deflate, br, zstd" \
        -H "Origin: $REFERER" \
        -H "Referer: $REFERER" \
        -H "Sec-GPC: 1" \
        -H "Connection: keep-alive" > "$TEMP_PLAYLIST"

    # Validate the file content
    if not test -s "$TEMP_PLAYLIST"; or not grep -q "#EXTM3U" "$TEMP_PLAYLIST"
        echo "❌ Error: Failed to fetch a valid M3U8 playlist. Check if the token expired."
        rm -f "$TEMP_PLAYLIST"
        return 1
    end

    echo "✅ Playlist loaded cleanly. Passing to yt-dlp..."

    # Pass local playlist with remote URL definitions and native mpegts mapping flags
    yt-dlp \
        --enable-file-urls \
        --hls-use-mpegts \
        --cookies-from-browser "firefox:$COOKIE_PATH" \
        --user-agent "$USER_AGENT" \
        --referer "$REFERER" \
        --limit-rate 3M \
        --concurrent-fragments 1 \
        --sleep-requests 15 \
        --file-access-retries infinite \
        --fragment-retries infinite \
        --bidi-workaround \
        "file://"(pwd)"/$TEMP_PLAYLIST"

    set -l rc $status

    # Clean up the manifest footprint
    rm -f "$TEMP_PLAYLIST"
    if test $rc -eq 0
        echo "🎉 Download complete!"
    end
    return $rc
end
