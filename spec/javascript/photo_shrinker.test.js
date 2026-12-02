import { afterEach, describe, expect, it, vi } from "vitest"
import { exifSegment, shrink, withExif } from "../../app/javascript/lib/photo_shrinker"

// A minimal JPEG header: SOI, a JFIF APP0, an EXIF APP1 (big or little endian TIFF, one IFD entry: the orientation),
// then the start of the pixels.
const jpeg = ({ little = false, orientation = 6, exif = true } = {}) => {
  const u16 = (value) => (little ? [ value & 0xFF, value >> 8 ] : [ value >> 8, value & 0xFF ])
  const u32 = (value) => (little ? [ value, 0, 0, 0 ] : [ 0, 0, 0, value ])
  const tiff = [
    ...(little ? [ 0x49, 0x49 ] : [ 0x4D, 0x4D ]), ...u16(42), ...u32(8), // header, IFD at 8
    ...u16(1), ...u16(0x0112), ...u16(3), ...u32(1), ...u16(orientation), 0, 0, // one entry: orientation (SHORT)
    ...u32(0) // no next IFD
  ]
  const app1 = [ 0xFF, 0xE1, 0, 2 + 6 + tiff.length, 0x45, 0x78, 0x69, 0x66, 0, 0, ...tiff ]
  const app0 = [ 0xFF, 0xE0, 0, 4, 0x4A, 0x46 ]
  return new Uint8Array([ 0xFF, 0xD8, ...app0, ...(exif ? app1 : []), 0xFF, 0xDA, 0, 2 ])
}

const orientationOf = (segment, little) => new DataView(segment.buffer).getUint16(10 + 8 + 2 + 8, little)

describe("exifSegment", () => {
  it("finds the EXIF segment and sets its orientation upright, big endian", () => {
    const segment = exifSegment(jpeg().buffer)

    expect([ ...segment.subarray(0, 2) ]).toEqual([ 0xFF, 0xE1 ])
    expect(orientationOf(segment, false)).toBe(1)
  })

  it("does the same in little endian (most phones)", () => {
    const segment = exifSegment(jpeg({ little: true }).buffer)

    expect(orientationOf(segment, true)).toBe(1)
  })

  it("leaves the original untouched", () => {
    const original = jpeg()
    exifSegment(original.buffer)

    expect(exifSegment(jpeg().buffer)).toEqual(exifSegment(original.buffer))
    expect(original).toEqual(jpeg())
  })

  it("is null without EXIF, for a file that is not a JPEG, or a truncated one", () => {
    expect(exifSegment(jpeg({ exif: false }).buffer)).toBeNull()
    expect(exifSegment(new Uint8Array([ 0x89, 0x50, 0x4E, 0x47 ]).buffer)).toBeNull()
    expect(exifSegment(jpeg().slice(0, 14).buffer)).toBeNull()
  })
})

describe("withExif", () => {
  it("puts the EXIF segment after the JFIF one", () => {
    const exif = new Uint8Array([ 0xFF, 0xE1, 0, 2 ])
    const result = withExif(jpeg({ exif: false }), exif)

    expect([ ...result ]).toEqual([ 0xFF, 0xD8, 0xFF, 0xE0, 0, 4, 0x4A, 0x46, 0xFF, 0xE1, 0, 2, 0xFF, 0xDA, 0, 2 ])
  })

  it("puts it right after the start without a JFIF segment", () => {
    const result = withExif(new Uint8Array([ 0xFF, 0xD8, 0xFF, 0xDA ]), new Uint8Array([ 0xFF, 0xE1, 0, 2 ]))

    expect([ ...result ]).toEqual([ 0xFF, 0xD8, 0xFF, 0xE1, 0, 2, 0xFF, 0xDA ])
  })
})

describe("shrink", () => {
  afterEach(() => vi.unstubAllGlobals())

  it("sends the original when the web view cannot draw it", async () => {
    vi.stubGlobal("createImageBitmap", vi.fn().mockRejectedValue(new Error("unsupported")))
    const file = new File([ "x" ], "photo.heic", { type: "image/heic" })

    expect(await shrink(file)).toBe(file)
  })

  it("sends a small photo as it is", async () => {
    const close = vi.fn()
    vi.stubGlobal("createImageBitmap", vi.fn().mockResolvedValue({ width: 1200, height: 900, close }))
    const file = new File([ "x" ], "ficus.jpg", { type: "image/jpeg" })

    expect(await shrink(file)).toBe(file)
    expect(close).toHaveBeenCalled()
  })

  it("leaves anything but an image alone", async () => {
    const file = new File([ "x" ], "notes.txt", { type: "text/plain" })

    expect(await shrink(file)).toBe(file)
  })
})
