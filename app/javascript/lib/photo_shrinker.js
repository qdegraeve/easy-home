// Shrinks a photo in the phone before it is sent: the server keeps at most 2048 px anyway (Photos::Add), and a 4 MB
// original takes 20 s to go up over a mobile network, against 2 s once shrunk.
// The EXIF block of the original is copied into the shrunk JPEG, so that the server still reads the shooting date
// (a photo from the gallery keeps its own date). Its orientation is reset: the pixels are already upright. The server
// strips every metadata before storing (GPS included).
// Anything unexpected (a format the web view cannot draw, a canvas error): the original is sent, as before.

export const MAX_DIMENSION = 2048
const QUALITY = 0.85
const SMALL_ENOUGH = 1024 * 1024 // a small photo within the size is sent as it is

export async function shrink(file) {
  if (!file?.type?.startsWith("image/")) return file

  try {
    const bitmap = await createImageBitmap(file, { imageOrientation: "from-image" })
    const scale = Math.min(1, MAX_DIMENSION / Math.max(bitmap.width, bitmap.height))
    if (scale === 1 && file.size <= SMALL_ENOUGH) {
      bitmap.close()
      return file
    }

    const canvas = document.createElement("canvas")
    canvas.width = Math.round(bitmap.width * scale)
    canvas.height = Math.round(bitmap.height * scale)
    canvas.getContext("2d").drawImage(bitmap, 0, 0, canvas.width, canvas.height)
    bitmap.close()

    const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/jpeg", QUALITY))
    if (!blob || blob.size >= file.size) return file

    const exif = exifSegment(await file.arrayBuffer())
    const bytes = exif ? withExif(new Uint8Array(await blob.arrayBuffer()), exif) : blob
    const name = file.name.replace(/\.[^.]*$/, "") + ".jpg"
    return new File([ bytes ], name, { type: "image/jpeg", lastModified: file.lastModified })
  } catch {
    return file
  }
}

// The APP1 "Exif" segment of a JPEG (marker included), its orientation set to upright; null when there is none or
// when it cannot be read.
export function exifSegment(buffer) {
  try {
    const view = new DataView(buffer)
    if (view.getUint16(0) !== 0xFFD8) return null

    let offset = 2
    while (offset + 4 <= view.byteLength) {
      const marker = view.getUint16(offset)
      if ((marker & 0xFF00) !== 0xFF00 || marker === 0xFFDA) return null // start of the pixels: no EXIF before

      const size = view.getUint16(offset + 2)
      if (marker === 0xFFE1 && isExif(view, offset + 4)) {
        const segment = buffer.slice(offset, offset + 2 + size)
        resetOrientation(new DataView(segment))
        return new Uint8Array(segment)
      }
      offset += 2 + size
    }
    return null
  } catch {
    return null
  }
}

// The JPEG with the EXIF segment after its start (and after its JFIF segment, which comes first by convention).
export function withExif(jpeg, exif) {
  let at = 2
  if (jpeg[2] === 0xFF && jpeg[3] === 0xE0) at += 2 + ((jpeg[4] << 8) | jpeg[5])

  const result = new Uint8Array(jpeg.length + exif.length)
  result.set(jpeg.subarray(0, at), 0)
  result.set(exif, at)
  result.set(jpeg.subarray(at), at + exif.length)
  return result
}

function isExif(view, offset) {
  return [ 0x45, 0x78, 0x69, 0x66, 0, 0 ].every((byte, i) => view.getUint8(offset + i) === byte) // "Exif\0\0"
}

// Orientation (tag 0x0112 of the first IFD) set to 1: the server would otherwise turn the upright pixels again.
function resetOrientation(view) {
  const tiff = 10 // marker (2), size (2), "Exif\0\0" (6)
  const little = view.getUint16(tiff) === 0x4949
  const ifd = tiff + view.getUint32(tiff + 4, little)
  const count = view.getUint16(ifd, little)
  for (let i = 0; i < count; i++) {
    const entry = ifd + 2 + i * 12
    if (view.getUint16(entry, little) === 0x0112) view.setUint16(entry + 8, 1, little)
  }
}
