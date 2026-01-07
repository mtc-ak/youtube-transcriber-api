#!/usr/bin/ksh
###############################################################################
# Script Name : imonx_restore_loop.sh
# Purpose     : Monitor /IPCAS2/imonx/archives for archive + checksum files,
#               extract to /IPCAS2/imonx/archives_restore, then move extracted
#               "data" files to /IPCAS2/imonx/data, and finally remove both files.
# Interval    : Runs every 20 seconds in an infinite loop.
# Note        : Compatible with AIX tar (no -z, no -C option).
###############################################################################

SRC_DIR="/IPCAS2/imonx/archives"
DST_DIR="/IPCAS2/imonx/archives_restore"
FINAL_DIR="/IPCAS2/imonx/data"
ARCHIVE_NAME="imonx_data_json.tar.gz"
CHECKSUM_NAME="imonx_data_json.tar.gz.sha256"
LOG_FILE="/IPCAS2/imonx/log/restore.log"

mkdir -p "$DST_DIR" "$FINAL_DIR"

log_msg() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

while true
do
  if [ -f "${SRC_DIR}/${ARCHIVE_NAME}" ] && [ -f "${SRC_DIR}/${CHECKSUM_NAME}" ]; then
    log_msg "Detected both files. Starting extraction..."

    # Optional checksum verification
    if command -v sha256sum >/dev/null 2>&1; then
      cd "$SRC_DIR"
      sha256sum -c "$CHECKSUM_NAME"
      if [ $? -ne 0 ]; then
        log_msg "Checksum verification FAILED. Skipping extraction."
        sleep 20
        continue
      fi
    fi

    # Extract archive into restore directory
    cd "$DST_DIR"
    gzip -dc "${SRC_DIR}/${ARCHIVE_NAME}" | tar -xf -
    if [ $? -eq 0 ]; then
      log_msg "Extraction completed successfully."

      # Move extracted 'data' files into FINAL_DIR
      if [ -d "${DST_DIR}/data" ]; then
        mv "${DST_DIR}/data"/* "${FINAL_DIR}/" 2>/dev/null
        if [ $? -eq 0 ]; then
          log_msg "Moved extracted data files to ${FINAL_DIR}."
        else
          log_msg "WARNING: No files moved from ${DST_DIR}/data."
        fi
        rmdir "${DST_DIR}/data" 2>/dev/null
      fi

      # Remove source archive and checksum
      rm -f "${SRC_DIR}/${ARCHIVE_NAME}" "${SRC_DIR}/${CHECKSUM_NAME}"
      rm -rf  /IPCAS2/imonx/data/*.tmp
      log_msg "Source files removed."
    else
      log_msg "Extraction FAILED."
    fi
  fi

  sleep 20
done
