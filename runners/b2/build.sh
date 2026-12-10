#!/bin/bash

set -e
lib_path="../../lib/"
source ${lib_path}path.sh
source ${lib_path}util.sh

runner_name=$(get_runner)
root_dir=$(pwd)
bin_dir="${root_dir}/${runner_name}"
add_lib64_dir="$runner_name/lib64"
arch=$(uname -m)
source_dir="${root_dir}/${runner_name}-src"
publish_dir="/builds/runners/${runner_name}"
version="20260325-012804-2cd8e53"


InstallBuildDependencies() {
    # Required dependencies from Building-on-Unix.md
    deps="libglvnd-dev libgtk-4-dev uuid-dev libuv1-dev cmake ninja-build"
    install_deps $deps

    # TODO: Decide if we want to include video recording support
    deps="$deps libswresample-dev libavcodec-dev libavformat-dev libavutil-dev libswscale-dev libx264-dev"
    install_deps $deps

}


GetStableRelease() {
# Note: the source tar from get cannot be used as the submodules are missing (see https://github.com/tom-seddon/b2/blob/master/doc/Building.md).
#    src_url="https://github.com/tom-seddon/b2/archive/refs/tags/${src_archive}"
#    src_archive="${runner_name}-${version}.tar.gz"
#    wget ${src_url} -O ${src_archive}
#    tar xzf ${src_archive}

    # Get the tagged version from git.
    clone https://github.com/tom-seddon/b2.git ${source_dir} true "${runner_name}-${version}"
}

GetSources() {
    # b2 has submodules, so we must use --recursive
    clone https://github.com/tom-seddon/b2.git ${source_dir} true

    version="git-$(git rev-parse --short HEAD)"
    cd ${root_dir}
}

BuildProject() {
    cd ${source_dir}

    # This creates build directories automatically
    make init

    # Build the release version for Linux
    cd build/r.linux
    ninja
}

PackageProject() {
    cd $root_dir

    # Create packaging directory structure
    mkdir -p ${bin_dir}/bin
    mkdir -p ${bin_dir}/share/b2
    mkdir -p $add_lib64_dir

    # Copy the b2 binary (release build without debugger)
    cp -v ${source_dir}/build/r.linux/src/b2/b2 ${bin_dir}/bin/

    # Copy supporting files (assets)
    # b2 looks for assets in ../share/b2 relative to the binary
    cp -rv ${source_dir}/build/r.linux/src/b2/assets/* ${bin_dir}/share/b2/

    copy_links_and_file /usr/lib/x86_64-linux-gnu $add_lib64_dir libavcodec.so.61
    copy_links_and_file /usr/lib/x86_64-linux-gnu $add_lib64_dir libavformat.so.61
    copy_links_and_file /usr/lib/x86_64-linux-gnu $add_lib64_dir libavutil.so.59
    copy_links_and_file /usr/lib/x86_64-linux-gnu $add_lib64_dir libswscale.so.8

    # Create tarball
    dest_file="${runner_name}-${version}-${arch}.tar.gz"
    echo "Packaging to file $dest_file"
    tar czf ${dest_file} ${runner_name}
    mkdir -p $publish_dir
    cp -v $dest_file $publish_dir

    # Cleanup
    #rm -rf ${source_dir} ${bin_dir}
}

if [ $1 ]; then
    $1
else
    InstallBuildDependencies
    #GetStableRelease
    GetSources
    BuildProject
    PackageProject
fi
