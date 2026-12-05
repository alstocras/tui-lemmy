#!/usr/bin/env zsh
autoload -Uz colors && colors

pulled_data=$(curl -s "https://lemmy.dbzer0.com/api/v3/post/list?sort=Hot&limit=20")
look_for="name"
# hunt for any "title" in the posts array
titles=("${(@f)$(jq -r '.posts[].post.name // empty' <<< "$pulled_data")}")
bodies=("${(@0)$(jq -r '.posts[].post.body // empty' <<< "$pulled_data")}")

for i in {1..${#titles}}; do
	print "${titles[$i]} \n"
	print "   ${fg[red]}${bodies[$i]}${reset_color} \n"
done
