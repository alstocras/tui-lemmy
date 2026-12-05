#!/usr/bin/env zsh

pulled_data=$(curl -s "https://lemmy.dbzer0.com/api/v3/post/list?sort=Hot&limit=20")
# find important info
titles=("${(@f)$(jq -r '.posts[].post.name' <<< "$pulled_data")}")
bodies=("${(@0)$(jq -r '.posts[].post.body | . + "\u0000"' <<< "$pulled_data")}")

# let the user choose
chosen_post=$(gum choose "${titles[@]}")
chosen_post_index=${titles[(i)${chosen_post}]}

# print body
gum style --border normal --margin "1" --padding "1 1" --border-foreground 212 "$(echo "${bodies[$chosen_post_index]}" | glow)"
