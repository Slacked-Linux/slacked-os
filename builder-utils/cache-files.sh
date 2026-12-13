#!/bin/bash

prepare_files_for_cache_de() {
	mkdir -p "$SLACKED_BUILDER_PATH/caches"
	rm -rf "${SLACKED_BUILDER_PATH:?}/caches-bkp"
	cp -r "$SLACKED_BUILDER_PATH/caches/" "$SLACKED_BUILDER_PATH/caches-bkp"
	prepare_files_for_cache
}

prepare_files_for_cache() {
	# ldconfig to fix/update broken symlinks
	ldconfig -r "$MODULE_PATH/packages/"

	# copy mime packages to build /usr/share/mime/mime.cache
	mkdir -p "$SLACKED_BUILDER_PATH/caches/mime/packages"
	cp "$MODULE_PATH"/packages/usr/share/mime/packages/* "$SLACKED_BUILDER_PATH/caches/mime/packages" > /dev/null 2>&1

	# copy desktop files to build /usr/share/applications/mimeinfo.cache
	mkdir -p "$SLACKED_BUILDER_PATH/caches/applications"
	cp "$MODULE_PATH"/packages/usr/share/applications/*.desktop "$SLACKED_BUILDER_PATH/caches/applications/" > /dev/null 2>&1

	# copy glib schemas to build /usr/share/glib-2.0/schemas/gschemas.compiled
	mkdir -p "$SLACKED_BUILDER_PATH/caches/schemas"
	cp "$MODULE_PATH"/packages/usr/share/glib-2.0/schemas/*.xml "$SLACKED_BUILDER_PATH/caches/schemas/" > /dev/null 2>&1

	# copy gdkpixbuf files to build /usr/lib$SYSTEM_BITS/gdk-pixbuf-2.0/2.10.0/loaders.cache
	mkdir -p "$SLACKED_BUILDER_PATH/caches/gdk-pixbuf-2.0/2.10.0/loaders"
	cp "$MODULE_PATH"/packages/usr/lib"$SYSTEM_BITS"/gdk-pixbuf-2.0/2.10.0/loaders/*.so "$SLACKED_BUILDER_PATH/caches/gdk-pixbuf-2.0/2.10.0/loaders" > /dev/null 2>&1
}

generate_caches_de() {
	generate_caches
	restore_files_for_cache_de
}

restore_files_for_cache_de() {
	rm -r "${SLACKED_BUILDER_PATH:?}/caches"
	mv "$SLACKED_BUILDER_PATH/caches-bkp" "$SLACKED_BUILDER_PATH/caches"
}

generate_caches() {
	if [ -n "$(ls -A "$SLACKED_BUILDER_PATH/caches/mime/packages" 2>/dev/null)" ]; then
		mkdir -p "$MODULE_PATH/packages/usr/share/mime"
		update-mime-database "$SLACKED_BUILDER_PATH/caches/mime"
		cp "$SLACKED_BUILDER_PATH/caches/mime/mime.cache" "$MODULE_PATH/packages/usr/share/mime/"
	fi

	if [ -n "$(ls -A "$SLACKED_BUILDER_PATH/caches/applications" 2>/dev/null)" ]; then
		mkdir -p "$MODULE_PATH/packages/usr/share/applications"
		update-desktop-database "$SLACKED_BUILDER_PATH/caches/applications"
		cp -r "$SLACKED_BUILDER_PATH/caches/applications/mimeinfo.cache" "$MODULE_PATH/packages/usr/share/applications/"
	fi

	if [ -n "$(ls -A "$SLACKED_BUILDER_PATH/caches/schemas" 2>/dev/null)" ]; then
		mkdir -p "$MODULE_PATH/packages/usr/share/glib-2.0/schemas"
		glib-compile-schemas "$SLACKED_BUILDER_PATH/caches/schemas"
		cp -r "$SLACKED_BUILDER_PATH/caches/schemas/gschemas.compiled" "$MODULE_PATH/packages/usr/share/glib-2.0/schemas/"
	fi

	if [ -n "$(ls -A "$SLACKED_BUILDER_PATH/caches/gdk-pixbuf-2.0/2.10.0/loaders" 2>/dev/null)" ]; then
		mkdir -p "$MODULE_PATH/packages/usr/lib$SYSTEM_BITS/gdk-pixbuf-2.0/2.10.0"
		gdk-pixbuf-query-loaders "$SLACKED_BUILDER_PATH"/caches/gdk-pixbuf-2.0/2.10.0/loaders/*.so > "$MODULE_PATH/packages/usr/lib$SYSTEM_BITS/gdk-pixbuf-2.0/2.10.0/loaders.cache"
		sed -i "s|$SLACKED_BUILDER_PATH/caches|/usr/lib$SYSTEM_BITS|g" "$MODULE_PATH/packages/usr/lib$SYSTEM_BITS/gdk-pixbuf-2.0/2.10.0/loaders.cache"
	fi
}
