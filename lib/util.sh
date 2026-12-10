function clone {
    local repo_url=$1
    local source_dir=$2
    local recurse=$3
    local tag=$4
    local branch="master"

    if [ "$recurse" ]; then
        recurse="--recursive"
    else
        recurse=""
    fi
    if [ -d ${source_dir} ]; then
        echo "Updating sources"
        cd ${source_dir}
        git checkout $branch
        git clean -dfx
        git reset --hard
        git pull origin $branch
        cd ..
    else
        echo "Cloning sources"
        git clone ${recurse} ${repo_url} ${source_dir}
    fi
    if [ "$tag" ]; then
        cd ${source_dir}
        git checkout ${tag}
        cd ..
    fi
}


function install_deps {
    echo "Installing $@"
    sudo DEBIAN_FRONTEND=noninteractive /usr/bin/apt-get install -y --yes $@
}


function copy_links_and_file {
    local source="$1"
    local destination="$2"
    local filename="$3"
    local count=${4:-0}

    if [ $count -gt 100 ]; then
        echo "Error: copy_links_and_file() is looping"
        exit 1
    fi

    if [[ ! -e "$source/$filename" && ! -L "$source/$filename" ]]; then
        echo "Error: Source does not exist: $source/$filename"
        return 1
    fi

    # If this is a symbolic link
    if [[ -L "$source/$filename" ]]; then
        local link_target=$(readlink "$source/$filename")
        # Note: later enhancement may be to check the folders are the same.

        copy_links_and_file $source $destination $link_target $(( count + 1 ))

        # Recreate the symbolic link
        ln -sfv "$destination/$link_target" "$destination/$filename"
    else
        # Normal file
        cp -pfv "$source/$filename" "$destination"
    fi
}


