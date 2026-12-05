import { useState } from 'react';
import { Button, Icon } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import type { NTOSData } from '../layouts/NtosWindow';

type FileEntry = {
  id: number;
  name: string;
  label: string;
  type: string;
  size: number;
  locked: BooleanLike;
  copyable: BooleanLike;
};

type Drive = { used: number; capacity: number; files: FileEntry[] };
type Disk = Drive & { id: string; name: string };

type StoreProgram = {
  category: string;
  icon: string;
  filename: string;
  filedesc: string;
  fileinfo: string;
  size: number;
  installed: BooleanLike;
  compatible: BooleanLike;
  access: BooleanLike;
  verifiedsource: BooleanLike;
};

type CorporateProgram = {
  category: string;
  id: string;
  company: string;
  publisher: string;
  name: string;
  icon: string;
  description: string;
  size: number;
  installed: BooleanLike;
  authorized: BooleanLike;
};

type DesktopData = NTOSData & {
  desktop_drive?: Drive;
  desktop_disk?: Disk | null;
  desktop_store?: {
    online: BooleanLike;
    downloading: BooleanLike;
    downloadname: string;
    downloaddesc: string;
    downloadsize: number;
    downloadcompletion: number;
    emagged: BooleanLike;
    error: string | false;
    programs?: StoreProgram[];
  };
  desktop_corporate_store?: CorporateProgram[];
};

type Tab = 'apps' | 'control' | 'disk';

const actionButton = 'StyleGuide__cutButton StyleGuide__cutButton--cyan-dark';

export function NtosDesktop() {
  const { act, data } = useBackend<DesktopData>();
  const [selectedTab, setSelectedTab] = useState<Tab>('apps');
  const [storeOpen, setStoreOpen] = useState(false);
  const disk = data.desktop_disk;
  const activeTab = selectedTab === 'disk' && !disk ? 'control' : selectedTab;
  const appTools = ['ntsoftwarehub', 'filemanager'];
  const installedApps = (data.programs ?? []).filter(
    (app) =>
      !appTools.includes(app.name) && !app.name.startsWith('corp_catalog_'),
  );

  function chooseTab(tab: Tab) {
    setSelectedTab(tab);
    act('PC_store_mode', { visible: tab === 'control' && storeOpen });
  }

  function chooseStore(visible: boolean) {
    setStoreOpen(visible);
    act('PC_store_mode', { visible });
  }

  function ejectDisk() {
    chooseTab('control');
    act('PC_Eject_Disk', { name: 'Eject Disk' });
  }

  return (
    <NtosWindow title="CityLink" width={900} height={640}>
      <NtosWindow.Content
        fitted
        scrollable
        className="CyberpunkPanel StyleGuide NtosDesktop"
      >
        <nav
          className="StyleGuide__topTabs NtosDesktop__tabs"
          aria-label="Рабочий стол"
        >
          <button
            type="button"
            className={activeTab === 'apps' ? 'active' : undefined}
            aria-current={activeTab === 'apps' ? 'page' : undefined}
            onClick={() => chooseTab('apps')}
          >
            <Icon name="th-large" /> Приложения
          </button>
          <button
            type="button"
            className={activeTab === 'control' ? 'active' : undefined}
            aria-current={activeTab === 'control' ? 'page' : undefined}
            onClick={() => chooseTab('control')}
          >
            <Icon name="sliders" /> Контроль
          </button>
          {!!disk && (
            <button
              type="button"
              className={activeTab === 'disk' ? 'active' : undefined}
              aria-current={activeTab === 'disk' ? 'page' : undefined}
              onClick={() => chooseTab('disk')}
            >
              <Icon name="sd-card" /> Диск
            </button>
          )}
        </nav>
        <main
          className={
            activeTab === 'control' && storeOpen
              ? 'StyleGuide__blockShell NtosDesktop__surface NtosDesktop__surface--store'
              : 'StyleGuide__blockShell NtosDesktop__surface'
          }
        >
          {activeTab === 'apps' && (
            <>
              <header className="NtosDesktop__heading">
                <h1 className="StyleGuide__blockTitle">
                  Установленные приложения
                </h1>
                {!!data.alert_name && (
                  <span
                    className="StyleGuide__statusPill NtosDesktop__status"
                    style={{ borderColor: data.alert_color }}
                    title="Уровень тревоги"
                  >
                    {data.alert_name}
                  </span>
                )}
              </header>
              <div className="NtosDesktop__appGrid">
                {installedApps.map((app) => (
                  <button
                    key={app.name}
                    type="button"
                    className="NtosDesktop__tile"
                    title={app.running ? `${app.desc} · Свёрнуто` : app.desc}
                    onClick={() => act('PC_runprogram', { name: app.name })}
                  >
                    <span className="NtosDesktop__tileIcon">
                      <Icon name={app.icon || 'window-maximize'} />
                      {!!(app.running || app.alert) && (
                        <span className={app.alert ? 'alert' : ''} />
                      )}
                    </span>
                    <span className="NtosDesktop__tileName">{app.desc}</span>
                  </button>
                ))}
              </div>
              {!installedApps.length && <p>Приложений пока нет.</p>}
            </>
          )}
          {activeTab === 'control' && (
            <>
              <header className="NtosDesktop__heading">
                <h1 className="StyleGuide__blockTitle">Контроль</h1>
                <div className="StyleGuide__topTabSwitch NtosDesktop__switch">
                  <button
                    type="button"
                    className={!storeOpen ? 'active' : undefined}
                    aria-pressed={!storeOpen}
                    onClick={() => chooseStore(false)}
                  >
                    Память
                  </button>
                  <button
                    type="button"
                    className={storeOpen ? 'active' : undefined}
                    aria-pressed={storeOpen}
                    onClick={() => chooseStore(true)}
                  >
                    Магазин
                  </button>
                </div>
              </header>
              {data.desktop_drive && (
                <Capacity
                  drive={data.desktop_drive}
                  label="Память устройства"
                />
              )}
              {storeOpen ? (
                <DesktopStore />
              ) : (
                <>
                  {!!data.desktop_drive && (
                    <FileRows drive={data.desktop_drive} />
                  )}
                  <DeviceControls />
                </>
              )}
            </>
          )}
          {activeTab === 'disk' && !!disk && (
            <>
              <header className="NtosDesktop__heading">
                <h1 className="StyleGuide__blockTitle">{disk.name}</h1>
                <button
                  type="button"
                  className={actionButton}
                  onClick={ejectDisk}
                >
                  <Icon name="eject" /> Извлечь
                </button>
              </header>
              <Capacity drive={disk} label="Память диска" />
              <FileRows drive={disk} fromDisk />
            </>
          )}
        </main>
      </NtosWindow.Content>
    </NtosWindow>
  );
}

function Capacity({ drive, label }: { drive: Drive; label: string }) {
  return (
    <div className="StyleGuide__thinProgress NtosDesktop__capacity">
      <div className="StyleGuide__thinProgressMeta">
        <span>{label}</span>
        <b>
          {drive.used} / {drive.capacity} GQ
        </b>
      </div>
      <progress
        aria-label={label}
        value={drive.used}
        max={drive.capacity || 1}
      />
    </div>
  );
}

function FileRows({ drive, fromDisk }: { drive: Drive; fromDisk?: boolean }) {
  const { act, data } = useBackend<DesktopData>();
  const disk = data.desktop_disk;
  if (!drive.files.length) {
    return <p>Хранилище пусто.</p>;
  }
  return (
    <div className="NtosDesktop__rows">
      {drive.files.map((file) => (
        <div className="NtosDesktop__row" key={file.id}>
          <div
            className="NtosDesktop__file"
            title={`${file.name}.${file.type}`}
          >
            <Icon name={file.type === 'PRG' ? 'window-maximize' : 'file'} />
            <span>{file.label}</span>
          </div>
          <small>
            {file.type} · {file.size} GQ
          </small>
          <div className="NtosDesktop__rowActions">
            {!!disk && (
              <button
                type="button"
                className={actionButton}
                disabled={!file.copyable}
                title={
                  fromDisk ? 'Скопировать на компьютер' : 'Скопировать на диск'
                }
                onClick={() =>
                  act(fromDisk ? 'PC_disk_copy_in' : 'PC_disk_copy_out', {
                    id: file.id,
                    disk: disk.id,
                  })
                }
              >
                <Icon name={fromDisk ? 'download' : 'save'} />
              </button>
            )}
            {file.locked ? (
              <span className="NtosDesktop__locked" title="Системный файл">
                <Icon name="lock" />
              </span>
            ) : (
              <Button.Confirm
                className="NtosDesktop__delete"
                color="red"
                icon="trash"
                confirmIcon="check"
                confirmContent=""
                tooltip="Удалить"
                onClick={() =>
                  act(fromDisk ? 'PC_disk_delete' : 'PC_drive_delete', {
                    id: file.id,
                    disk: disk?.id,
                  })
                }
              />
            )}
          </div>
        </div>
      ))}
    </div>
  );
}

function DesktopStore() {
  const { act, data } = useBackend<DesktopData>();
  const [query, setQuery] = useState('');
  const [category, setCategory] = useState('');
  const [selection, setSelection] = useState('');
  const store = data.desktop_store;
  const free =
    (data.desktop_drive?.capacity ?? 0) - (data.desktop_drive?.used ?? 0);
  const catalog = [
    ...(store?.programs ?? [])
      .filter((app) => app.verifiedsource || store?.emagged)
      .map((app) => ({
        key: app.filename,
        name: app.filedesc,
        publisher: 'CityLink',
        category: app.category || 'Инструменты',
        icon: app.icon,
        description: app.fileinfo,
        size: app.size,
        state: app.installed
          ? 'Установлено'
          : !store?.online
            ? 'Нет связи'
            : !app.compatible
              ? 'Несовместимо'
              : !app.access
                ? 'Нет доступа'
                : app.size > free
                  ? 'Нет места'
                  : '',
        download: () => act('PC_store_download', { name: app.filename }),
      })),
    ...(data.desktop_corporate_store ?? []).map((app) => ({
      key: `${app.company}/${app.id}`,
      name: app.name,
      publisher: app.publisher,
      category: app.category || 'Управление',
      icon: app.icon,
      description: app.description,
      size: app.size,
      state: app.installed
        ? 'Установлено'
        : !app.authorized
          ? 'Нужен ключ'
          : app.size > free
            ? 'Нет места'
            : '',
      download: () =>
        act('PC_store_corporate', { company: app.company, app: app.id }),
    })),
  ];
  const categories = [...new Set(catalog.map((app) => app.category))].sort(
    (first, second) => first.localeCompare(second, 'ru'),
  );
  const activeCategory = categories.includes(category) ? category : '';
  const search = query.trim().toLowerCase();
  const listings = catalog.filter(
    (app) =>
      (!activeCategory || app.category === activeCategory) &&
      `${app.name} ${app.publisher}`.toLowerCase().includes(search),
  );
  const selected = listings.find((app) => app.key === selection) ?? listings[0];
  return (
    <section className="NtosDesktop__store">
      {!!store?.downloading && (
        <div
          role="status"
          className="StyleGuide__thinProgress NtosDesktop__capacity"
        >
          <div className="StyleGuide__thinProgressMeta">
            <span>Загрузка · {store.downloaddesc || store.downloadname}</span>
          </div>
          <progress
            value={store.downloadcompletion}
            max={store.downloadsize || 1}
          />
        </div>
      )}
      {!!store?.error && (
        <div className="NtosDesktop__notice">
          <span>
            Не удалось сохранить приложение. Проверьте ключ и свободное место.
          </span>
          <button
            type="button"
            className={actionButton}
            onClick={() => act('PC_store_reset')}
          >
            Закрыть
          </button>
        </div>
      )}
      <input
        className="StyleGuide__textInput StyleGuide__textInput--cyan NtosDesktop__search"
        aria-label="Поиск в магазине"
        placeholder="Найти приложение"
        value={query}
        onChange={(event) => setQuery(event.currentTarget.value)}
      />
      {categories.length > 1 && (
        <div
          className="StyleGuide__topTabSwitch NtosDesktop__storeCategories"
          role="group"
          aria-label="Тип приложения"
        >
          {['', ...categories].map((option) => (
            <button
              type="button"
              key={option}
              className={option === activeCategory ? 'active' : undefined}
              aria-pressed={option === activeCategory}
              onClick={() => setCategory(option)}
            >
              {option || 'Все'}
            </button>
          ))}
        </div>
      )}
      {selected ? (
        <div className="NtosDesktop__storeLayout">
          <div className="NtosDesktop__storeList" key={activeCategory}>
            {listings.map((app) => (
              <button
                type="button"
                key={app.key}
                className={
                  selected.key === app.key
                    ? 'StyleGuide__dataCard active'
                    : 'StyleGuide__dataCard'
                }
                aria-pressed={selected.key === app.key}
                onClick={() => setSelection(app.key)}
              >
                <Icon name={app.icon || 'window-maximize'} />
                <span>
                  {app.name}
                  <small>{app.publisher}</small>
                </span>
              </button>
            ))}
          </div>
          <article className="StyleGuide__blockShell NtosDesktop__product">
            <div className="NtosDesktop__tileIcon">
              <Icon name={selected.icon || 'window-maximize'} />
            </div>
            <h2 className="StyleGuide__blockTitle">{selected.name}</h2>
            <small>
              {selected.publisher} · {selected.size} GQ
            </small>
            {!!selected.description && <p>{selected.description}</p>}
            <button
              type="button"
              className={actionButton}
              disabled={!!selected.state || !!store?.downloading}
              onClick={selected.download}
            >
              <Icon name="download" /> {selected.state || 'Установить'}
            </button>
          </article>
        </div>
      ) : (
        <p>Приложения не найдены.</p>
      )}
    </section>
  );
}

function DeviceControls() {
  const { act, data } = useBackend<DesktopData>();
  const {
    proposed_login: card,
    pai,
    removable_media = [],
    programs = [],
  } = data;
  const fileManager = programs.find((app) => app.name === 'filemanager');
  return (
    <div className="NtosDesktop__devices">
      {!!card?.IDInserted && (
        <button
          type="button"
          className={actionButton}
          onClick={() => act('PC_Eject_Disk', { name: 'ID' })}
        >
          <Icon name="id-card" /> {card.IDName || 'Извлечь ID'}
        </button>
      )}
      {!!data.can_write_crypto_key && (
        <button
          type="button"
          className={actionButton}
          onClick={() => act('PC_Write_Crypto_Key')}
        >
          <Icon name="key" /> Записать ключи
        </button>
      )}
      {!!data.has_light && (
        <>
          <button
            type="button"
            className={actionButton}
            onClick={() => act('PC_toggle_light')}
          >
            <Icon name="lightbulb" />{' '}
            {data.light_on ? 'Выключить фонарь' : 'Включить фонарь'}
          </button>
          <button
            type="button"
            className={actionButton}
            onClick={() => act('PC_light_color')}
          >
            Цвет фонаря
          </button>
        </>
      )}
      {removable_media
        .filter((name) => name !== 'Eject Disk')
        .map((name) => (
          <button
            type="button"
            key={name}
            className={actionButton}
            onClick={() => act('PC_Eject_Disk', { name })}
          >
            <Icon name="eject" /> {name}
          </button>
        ))}
      {!!pai && (
        <>
          <button
            type="button"
            className={actionButton}
            onClick={() => act('PC_Pai_Interact', { option: 'interact' })}
          >
            Настроить пИИ
          </button>
          <button
            type="button"
            className={actionButton}
            onClick={() => act('PC_Pai_Interact', { option: 'eject' })}
          >
            Извлечь пИИ
          </button>
        </>
      )}
      {!!fileManager && (
        <button
          type="button"
          className={actionButton}
          onClick={() => act('PC_runprogram', { name: fileManager.name })}
        >
          <Icon name="folder" /> {fileManager.desc}
        </button>
      )}
    </div>
  );
}
