#!/usr/bin/env zsh
autoload -Uz colors && colors

pulled_data=$(curl -s "https://lemmy.dbzer0.com/api/v3/post/list?sort=Hot&limit=20")
# find important info
titles=("${(@f)$(jq -r '.posts[].post.name' <<< "$pulled_data")}")
bodies=("${(@0)$(jq -r '.posts[].post.body | . + "\u0000"' <<< "$pulled_data")}")

# let the user choose
chosen_post=$(gum choose "${titles[@]}")
chosen_post_index=${titles[(i)${chosen_post}]}

# print body
echo "${bodies[$chosen_post_index]}" | glow
