#!/usr/bin/env zsh

# init vars
pulled_data=""
titles=()
bodies=()
chosen_post=""
chosen_post_index=""
key_pressed=""

function home() {
	pulled_data=$(curl -s "https://lemmy.dbzer0.com/api/v3/post/list?sort=Hot&limit=20")
	# find important info
	titles=("${(@f)$(jq -r '.posts[].post.name' <<< "$pulled_data")}")
	bodies=("${(@0)$(jq -r '.posts[].post.body | . + "\u0000"' <<< "$pulled_data")}")

	# let the user choose
	chosen_post=$(gum choose "${titles[@]}")
	chosen_post_index=${titles[(Ie)${chosen_post}]}
}
function read_post() {
	# print body
	gum style --border normal --margin "1" --padding "1 1" --border-foreground 212 "$(echo "${bodies[$chosen_post_index]}" | glow)"
}

home
read_post

# main view loop
while true; do
	if [[ $key_pressed = $'\e' ]]; then
		home
		read_post
		key_pressed=""
	else
		read -k1 -s key_pressed
	fi
done
