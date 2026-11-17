// Data awal yang diisi sekali saat database pertama kali dibuat.

/// Kategori bawaan (US-02 AC5).
const seedCategories = <({String name, String icon, String color})>[
  (name: 'Hiburan', icon: 'movie', color: '#E11D48'),
  (name: 'Musik', icon: 'music_note', color: '#16A34A'),
  (name: 'Produktivitas', icon: 'work', color: '#2563EB'),
  (name: 'Penyimpanan Cloud', icon: 'cloud', color: '#0891B2'),
  (name: 'Pendidikan', icon: 'school', color: '#F59E0B'),
  (name: 'Lainnya', icon: 'category', color: '#6B7280'),
];

/// Layanan populer untuk katalog (US-03, rilis 2). `categoryName` harus ada
/// di [seedCategories].
const seedCatalogServices = <({String name, String categoryName})>[
  (name: 'Netflix', categoryName: 'Hiburan'),
  (name: 'Disney+ Hotstar', categoryName: 'Hiburan'),
  (name: 'Prime Video', categoryName: 'Hiburan'),
  (name: 'Vidio', categoryName: 'Hiburan'),
  (name: 'Viu', categoryName: 'Hiburan'),
  (name: 'WeTV', categoryName: 'Hiburan'),
  (name: 'iQIYI', categoryName: 'Hiburan'),
  (name: 'HBO GO', categoryName: 'Hiburan'),
  (name: 'Spotify', categoryName: 'Musik'),
  (name: 'YouTube Premium', categoryName: 'Musik'),
  (name: 'Apple Music', categoryName: 'Musik'),
  (name: 'Joox', categoryName: 'Musik'),
  (name: 'YouTube Music', categoryName: 'Musik'),
  (name: 'Microsoft 365', categoryName: 'Produktivitas'),
  (name: 'Notion', categoryName: 'Produktivitas'),
  (name: 'Canva Pro', categoryName: 'Produktivitas'),
  (name: 'ChatGPT Plus', categoryName: 'Produktivitas'),
  (name: 'Adobe Creative Cloud', categoryName: 'Produktivitas'),
  (name: 'Google One', categoryName: 'Penyimpanan Cloud'),
  (name: 'iCloud+', categoryName: 'Penyimpanan Cloud'),
  (name: 'Dropbox', categoryName: 'Penyimpanan Cloud'),
  (name: 'Duolingo Super', categoryName: 'Pendidikan'),
  (name: 'Coursera Plus', categoryName: 'Pendidikan'),
  (name: 'Ruangguru', categoryName: 'Pendidikan'),
  (name: 'Xbox Game Pass', categoryName: 'Lainnya'),
];
