#!/usr/bin/env zsh

# init vars
pulled_data=""
titles=()
bodies=()
chosen_post=""
chosen_post_index=""

function home() {
	pulled_data=$(curl -s "https://lemmy.dbzer0.com/api/v3/post/list?sort=Hot&limit=20")
	# find important info
	titles=("${(@f)$(jq -r '.posts[].post.name' <<< "$pulled_data")}")
	bodies=("${(@0)$(jq -r '.posts[].post.body | . + "\u0000"' <<< "$pulled_data")}")

	# let the user choose
	chosen_post=$(gum choose "${titles[@]}")
	chosen_post_index=${titles[(Ie)${chosen_post}]}
}

home

# print body
gum style --border normal --margin "1" --padding "1 1" --border-foreground 212 "$(echo "${bodies[$chosen_post_index]}" | glow)"

while true; do
	read -k1 key_pressed
	if [[ $key_pressed = "q" ]]; then
		home
	fi
done
