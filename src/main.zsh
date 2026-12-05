#!/usr/bin/env zsh

# colours
export GUM_CHOOSE_CURSOR_FOREGROUND=9
export GUM_CHOOSE_ITEM_FOREGROUND=7
export GUM_CHOOSE_HEADER_FOREGROUND=1
export FOREGROUND=7
export BORDER=rounded
export BORDER_FOREGROUND=1
export PADDING="0 0"

# check if the required tools are present:
viu_output=$(viu --version)
gum_output=$(gum --version)
glow_output=$(glow --version)

# install if not
if [[ glow_output == "zsh: command not found: glow" ]]; then
	go install charm.land/glow/v3@latest
fi
if [[ gum_output == "zsh: command not found: gum" ]]; then
	go install charm.land/gum/v2@latest
fi
if [[ viu_output == "zsh: command not found: viu" ]]; then
	cargo install viu
fi

# init vars
pulled_data=""
titles=()
bodies=()
chosen_post=""
chosen_post_index=""
key_pressed=""
app_data="$HOME/.tui-lemmy"
lemmy_instance_file="${app_data}/instance.dat"

mkdir -p "$app_data"
if [[ ! -f $lemmy_instance_file ]]; then
	lemmy_instance=$(gum input --placeholder "instance URL (you wont need to do this again)")
	echo "$lemmy_instance" > "$lemmy_instance_file"
fi
lemmy_instance=$(/usr/bin/cat $lemmy_instance_file)

function home() {
	clear
	pulled_data=$(curl -s "https://${lemmy_instance}/api/v3/post/list?sort=Hot&limit=20")
	# find important info
	titles=("${(@f)$(jq -r '.posts[].post.name' <<< "$pulled_data")}")
	bodies=("${(@0)$(jq -r '.posts[].post.body | . + "\u0000"' <<< "$pulled_data")}")
	img_links=("${(@f)$(jq -r '.posts[].image_details.link' <<< "$pulled_data")}")
	comm_names=("${(@f)$(jq -r '.posts[].community.name' <<< "$pulled_data")}")

	# let the user choose
	chosen_post=$(gum choose "${titles[@]}")
	chosen_post_index=${titles[(Ie)${chosen_post}]}
}
function read_post() {
	clear
	# print community name & user info
	gum style "!${comm_names[$chosen_post_index]}@${lemmy_instance}"
	# print body
	gum style "$(echo "${bodies[$chosen_post_index]}" | glow)"

	img_path="/tmp/lemmy-tui/images"
	mkdir -p "$img_path"
	curl -so "${img_path}/current-image.webp" "${img_links[$chosen_post_index]}" # pull image to the path
	viu "${img_path}/current-image.webp" # see it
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
