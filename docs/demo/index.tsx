import {
  AppWindow,
  ChevronLeft,
  ChevronRight,
  CircleCheck,
  Clock,
  Download,
  File,
  Folder,
  FolderDown,
  ImageDown,
  LayoutGrid,
  List,
  ListChecks,
  Monitor,
  Radio,
  Search,
  Share,
} from 'lucide-react'
import type { ReactNode } from 'react'
import { Bar, Collapse, Count, Fly, Popover, Roll, Stage, Text, Window, type Act } from '../../kit'
import './dropline.css'

// Dropline, a menu-bar app that turns HEIC photos into JPEGs. The user opens
// its panel from the menu bar: it is watching Downloads. A photo arrives over
// AirDrop and lands in Downloads; Dropline flips to Converting, a copy of the
// photo travels into Latest Export, the count rolls and it goes back to
// watching. A click on the menu-bar icon closes the panel and the arrival
// leaves with it, which is where the loop began.

type S = { open: boolean; arrived: boolean; converting: boolean; held: boolean; go: boolean; landed: boolean; done: boolean }
const initial: S = { open: false, arrived: false, converting: false, held: false, go: false, landed: false, done: false }

const HEIC = 'IMG_4821.HEIC'
const JPEG_OLD = 'IMG_4820.jpg'
const JPEG_NEW = 'IMG_4821.jpg'

const PHOTO = new URL('../wikipedia/kawaguchiko.jpg', import.meta.url).href
const OLD_PHOTO = new URL('../wikipedia/fuji.jpg', import.meta.url).href
const MENUBAR = new URL('./menubar.png', import.meta.url).href

type Kind = 'folder' | 'doc' | 'image'
const ROWS: { kind: Kind; name: number; date: number; size: number; type: number }[] = [
  { kind: 'folder', name: 92, date: 88, size: 14, type: 40 },
  { kind: 'doc', name: 124, date: 80, size: 34, type: 72 },
  { kind: 'image', name: 104, date: 84, size: 38, type: 64 },
  { kind: 'folder', name: 70, date: 92, size: 14, type: 40 },
  { kind: 'doc', name: 86, date: 90, size: 30, type: 78 },
  { kind: 'image', name: 112, date: 76, size: 36, type: 64 },
  { kind: 'folder', name: 116, date: 84, size: 14, type: 40 },
  { kind: 'doc', name: 98, date: 78, size: 40, type: 70 },
  { kind: 'image', name: 80, date: 88, size: 34, type: 64 },
  { kind: 'doc', name: 108, date: 82, size: 32, type: 74 },
  { kind: 'folder', name: 88, date: 86, size: 14, type: 40 },
  { kind: 'doc', name: 118, date: 80, size: 36, type: 72 },
  { kind: 'image', name: 94, date: 84, size: 38, type: 64 },
  { kind: 'doc', name: 76, date: 90, size: 30, type: 78 },
]

async function script(a: Act<S>) {
  await a.wait(600)

  // 1. Open Dropline from the menu bar: it is watching Downloads
  a.mark('open')
  await a.click({ at: 'mb-icon' })
  await a.set({ open: true })
  a.move({ at: 'desk', x: 0.5, y: 0.5 })
  await a.wait(1300)

  // 2. A photo arrives over AirDrop and lands in Downloads
  a.mark('arrive')
  await a.set({ arrived: true })
  await a.wait(900)

  // 3. Dropline picks it up: Converting, and a JPEG copy travels to Latest Export
  a.mark('convert')
  await a.set({ converting: true })
  await a.wait(300)
  await a.set({ held: true })
  await a.wait(260)
  await a.set({ go: true })
  await a.wait(800)

  // 4. It lands: the export, the count, back to watching
  a.mark('done')
  await a.set({ landed: true, done: true, converting: false })
  await a.wait(220)
  await a.set({ go: false, held: false })
  await a.wait(2600)

  // 5. Close the panel from its icon; the arrival leaves with it
  a.mark('close')
  await a.click({ at: 'mb-icon' })
  await a.set({ open: false })
  await a.wait(120)
  await a.set({ arrived: false })
  await a.wait(500)
  a.snap({ done: false, landed: false })
  a.move({ at: 'desk', x: 0.5, y: 0.5 })
  await a.wait(700)
}

export default function DroplineDemo() {
  return (
    <Stage<S>
      width={860}
      height={480}
      initial={initial}
      script={script}
      poster={{ open: true, arrived: true, converting: false, held: false, go: false, landed: false, done: true }}
      accent="#0a6de6"
      greys="cool"
      fidelity="standard"
      cursor={{ at: { at: 'desk', x: 0.5, y: 0.5 } }}
      className="dl"
    >
      {(s, rect) => (
        <>
          <MenuBar on={s.open} />
          <div className="dl-desk" data-target="desk" />

          <Window
            className="dl-window"
            style={{ left: 50, top: 50, width: 880, height: 520 }}
            sidebarWidth={164}
            sidebar={<Sidebar />}
            lead={
              <span className="dlf-lead">
                <span className="dlf-nav">
                  <ChevronLeft size={17} strokeWidth={1.75} />
                  <ChevronRight size={17} strokeWidth={1.75} className="dlf-nav-off" />
                </span>
                <span className="dlf-heading">Downloads</span>
              </span>
            }
            toolbar={
              <span className="dlf-tools">
                <span className="dlf-views">
                  <span className="dlf-view">
                    <LayoutGrid size={14} strokeWidth={1.75} />
                  </span>
                  <span className="dlf-view" data-on>
                    <List size={15} strokeWidth={1.75} />
                  </span>
                </span>
                <Share size={15} strokeWidth={1.75} />
                <Search size={15} strokeWidth={1.75} />
              </span>
            }
            body={{ className: 'dlf-body', 'data-crop': true }}
          >
            <div className="dlf-list" style={{ ['--cols' as string]: 'minmax(0, 1fr) 120px 64px 90px' }}>
              <div className="dlf-head">
                <span>Name</span>
                <span>Date Modified</span>
                <span>Size</span>
                <span>Kind</span>
              </div>
              <div className="dlf-rows">
                <div className="dlf-stripes" aria-hidden>
                  {Array.from({ length: ROWS.length + 2 }, (_, i) => (
                    <span key={i} />
                  ))}
                </div>
                <Collapse open={s.arrived} reveal="drop">
                  <div className="dlf-row dl-new" data-fresh={s.arrived || undefined}>
                    <span className="dlf-name">
                      <span className="dlf-name__drag">
                        <span className="dlf-thumb" data-target="heic-thumb">
                          <img className="dlf-photo" src={PHOTO} alt="" draggable={false} />
                        </span>
                        <span className="dlf-name__text">{HEIC}</span>
                      </span>
                    </span>
                    <Text style={{ fontSize: 12.5 }}>Today at 9:41</Text>
                    <Text style={{ fontSize: 12.5 }}>2.8 MB</Text>
                    <Text style={{ fontSize: 12.5 }}>HEIF Image</Text>
                  </div>
                </Collapse>
                {ROWS.map((r, i) => (
                  <Row key={i} r={r} />
                ))}
              </div>
            </div>
          </Window>

          <Popover show={s.open} origin="top right" className="dl-panel">
            <Panel s={s} />
          </Popover>

          <Fly from={rect('heic-thumb')} to={rect('export-thumb')} go={s.go} held={s.held} duration={760} className={s.landed ? "dl-fly dl-fly--landed" : "dl-fly"}>
            <img className="dlf-photo" src={PHOTO} alt="" draggable={false} />
          </Fly>
        </>
      )}
    </Stage>
  )
}

function MenuBar({ on }: { on: boolean }) {
  return (
    <div className="dl-menubar">
      <span className="dl-menubar__side">
        <Bar w={30} h={7} tone={5} />
        <Bar w={22} h={6} tone={4} />
        <Bar w={26} h={6} tone={4} />
        <Bar w={20} h={6} tone={4} />
      </span>
      <span className="dl-menubar__side">
        <span className="dl-mb-icon" data-target="mb-icon" data-on={on || undefined}>
          <img src={MENUBAR} alt="Dropline" draggable={false} />
        </span>
        <Bar w={14} h={10} r={3} tone={4} />
        <Bar w={14} h={10} r={3} tone={4} />
        <Bar w={16} h={10} r={3} tone={4} />
        <Bar w={14} h={10} r={3} tone={4} />
        <span className="dl-clock">Mon 9:41</span>
      </span>
    </div>
  )
}

function Panel({ s }: { s: S }) {
  const status = s.converting ? 'Converting' : 'Watching Downloads'
  return (
    <div className="dl-stack">
      <div className="dl-card dl-hero">
        <div className="dl-hero__top">
          <div className="dl-hero__titles">
            <div className="dl-title">Dropline</div>
            <div className="dl-status" data-busy={s.converting || undefined}>
              <Roll variant="fade">{status}</Roll>
            </div>
          </div>
          <span className="dl-badge" data-busy={s.converting || undefined}>
            <img src={MENUBAR} alt="" draggable={false} />
          </span>
        </div>
        <div className="dl-msg">Incoming HEIC photos are turned into share-ready JPEGs automatically.</div>
      </div>

      <div className="dl-card dl-stat">
        <ListChecks size={14} strokeWidth={1.75} />
        <span className="dl-stat__count">
          <Count value={s.done ? 42 : 41} /> processed
        </span>
      </div>

      <FolderRow icon={<FolderDown size={15} strokeWidth={1.75} />} label="Source" name="Downloads" path={118} />
      <FolderRow icon={<ImageDown size={15} strokeWidth={1.75} />} label="Output" name="JPEG Exports" path={140} />

      <div className="dl-card dl-row">
        <CircleCheck size={15} strokeWidth={1.75} className="dl-row__icon" />
        <div className="dl-row__text">
          <div className="dl-caption">Latest Export</div>
          <div className="dl-name">
            <Roll>{s.done ? JPEG_NEW : JPEG_OLD}</Roll>
          </div>
        </div>
        <span className="dl-thumb" data-target="export-thumb">
          <img className="dlf-photo" data-show={!s.done || undefined} src={OLD_PHOTO} alt="" draggable={false} />
          <img className="dlf-photo" data-show={s.done || undefined} src={PHOTO} alt="" draggable={false} />
        </span>
      </div>
    </div>
  )
}

function FolderRow({ icon, label, name, path }: { icon: ReactNode; label: string; name: string; path: number }) {
  return (
    <div className="dl-card dl-row">
      <span className="dl-row__icon">{icon}</span>
      <div className="dl-row__text">
        <div className="dl-caption">{label}</div>
        <div className="dl-name">{name}</div>
        <Bar w={path} h={5} tone={2} className="dl-path" />
      </div>
      <span className="dl-change">Change</span>
    </div>
  )
}

function Sidebar() {
  const item = (icon: ReactNode, label: ReactNode, extra?: Record<string, unknown>) => (
    <div className="dlf-side__item" {...extra}>
      <span className="dlf-side__icon">{icon}</span>
      {label}
    </div>
  )
  const ic = { size: 15, strokeWidth: 1.6 }
  return (
    <div className="dlf-side">
      <Bar w={44} h={5} tone={3} className="dlf-side__label" />
      {item(<Radio {...ic} />, <Text>AirDrop</Text>)}
      {item(<Clock {...ic} />, <Bar w={46} h={6} tone={3} />)}
      {item(<AppWindow {...ic} />, <Bar w={64} h={6} tone={3} />)}
      {item(<Monitor {...ic} />, <Bar w={42} h={6} tone={3} />)}
      {item(<Download {...ic} />, <Text>Downloads</Text>, { 'data-current': true })}
      {item(<Folder {...ic} />, <Text>JPEG Exports</Text>)}
      <Bar w={52} h={5} tone={3} className="dlf-side__label" />
      {item(<Folder {...ic} />, <Bar w={56} h={6} tone={3} />)}
      {item(<Folder {...ic} />, <Bar w={70} h={6} tone={3} />)}
    </div>
  )
}

function Row({ r }: { r: (typeof ROWS)[number] }) {
  return (
    <div className="dlf-row">
      <span className="dlf-name">
        <span className="dlf-name__drag">
          {r.kind === 'folder' ? (
            <Folder size={16} strokeWidth={1.25} className="dlf-folder" />
          ) : r.kind === 'doc' ? (
            <File size={16} strokeWidth={1.25} className="dlf-doc" />
          ) : (
            <span className="dlf-thumb">
              <img className="dlf-photo" src={OLD_PHOTO} alt="" draggable={false} />
            </span>
          )}
          <Bar w={r.name} h={6} tone={3} />
        </span>
      </span>
      <Bar w={r.date} h={6} tone={2} />
      {r.kind === 'folder' ? <Bar w={r.size} h={2} tone={3} /> : <Bar w={r.size} h={6} tone={2} />}
      <Bar w={r.type} h={6} tone={2} />
    </div>
  )
}
