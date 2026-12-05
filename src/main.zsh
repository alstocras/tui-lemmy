#!/usr/bin/env zsh
autoload -Uz colors && colors

pulled_data=$(curl -s "https://lemmy.dbzer0.com/api/v3/post/list?sort=Hot&limit=20")
# hunt for any "title" in the posts array
titles=("${(@f)$(jq -r '.posts[].post.name // empty' <<< "$pulled_data")}")
# look for body
bodies=("${(@0)$(jq -r '.posts[].post.body // empty | . + "\u0000"' <<< "$pulled_data")}")

for i in {1..${#titles}}; do
	print "${titles[$i]}"
	echo "${bodies[$i]}" | glow -w 100
done
