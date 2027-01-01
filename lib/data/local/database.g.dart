// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ComicsTable extends Comics with TableInfo<$ComicsTable, Comic> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ComicsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _fileMtimeMeta = const VerificationMeta(
    'fileMtime',
  );
  @override
  late final GeneratedColumn<double> fileMtime = GeneratedColumn<double>(
    'file_mtime',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seriesMeta = const VerificationMeta('series');
  @override
  late final GeneratedColumn<String> series = GeneratedColumn<String>(
    'series',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _issueMeta = const VerificationMeta('issue');
  @override
  late final GeneratedColumn<String> issue = GeneratedColumn<String>(
    'issue',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _volumeMeta = const VerificationMeta('volume');
  @override
  late final GeneratedColumn<String> volume = GeneratedColumn<String>(
    'volume',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<String> year = GeneratedColumn<String>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<String> month = GeneratedColumn<String>(
    'month',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publisherMeta = const VerificationMeta(
    'publisher',
  );
  @override
  late final GeneratedColumn<String> publisher = GeneratedColumn<String>(
    'publisher',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta(
    'pageCount',
  );
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _writerMeta = const VerificationMeta('writer');
  @override
  late final GeneratedColumn<String> writer = GeneratedColumn<String>(
    'writer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pencillerMeta = const VerificationMeta(
    'penciller',
  );
  @override
  late final GeneratedColumn<String> penciller = GeneratedColumn<String>(
    'penciller',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inkerMeta = const VerificationMeta('inker');
  @override
  late final GeneratedColumn<String> inker = GeneratedColumn<String>(
    'inker',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coloristMeta = const VerificationMeta(
    'colorist',
  );
  @override
  late final GeneratedColumn<String> colorist = GeneratedColumn<String>(
    'colorist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lettererMeta = const VerificationMeta(
    'letterer',
  );
  @override
  late final GeneratedColumn<String> letterer = GeneratedColumn<String>(
    'letterer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editorMeta = const VerificationMeta('editor');
  @override
  late final GeneratedColumn<String> editor = GeneratedColumn<String>(
    'editor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverArtistMeta = const VerificationMeta(
    'coverArtist',
  );
  @override
  late final GeneratedColumn<String> coverArtist = GeneratedColumn<String>(
    'cover_artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currentPageMeta = const VerificationMeta(
    'currentPage',
  );
  @override
  late final GeneratedColumn<int> currentPage = GeneratedColumn<int>(
    'current_page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastReadMeta = const VerificationMeta(
    'lastRead',
  );
  @override
  late final GeneratedColumn<double> lastRead = GeneratedColumn<double>(
    'last_read',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceUrlMeta = const VerificationMeta(
    'sourceUrl',
  );
  @override
  late final GeneratedColumn<String> sourceUrl = GeneratedColumn<String>(
    'source_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mangaMeta = const VerificationMeta('manga');
  @override
  late final GeneratedColumn<String> manga = GeneratedColumn<String>(
    'manga',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imprintMeta = const VerificationMeta(
    'imprint',
  );
  @override
  late final GeneratedColumn<String> imprint = GeneratedColumn<String>(
    'imprint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _webMeta = const VerificationMeta('web');
  @override
  late final GeneratedColumn<String> web = GeneratedColumn<String>(
    'web',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    filePath,
    fileMtime,
    title,
    series,
    issue,
    volume,
    year,
    month,
    publisher,
    summary,
    pageCount,
    writer,
    penciller,
    inker,
    colorist,
    letterer,
    editor,
    coverArtist,
    currentPage,
    lastRead,
    sourceUrl,
    status,
    manga,
    notes,
    imprint,
    genre,
    web,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'comics';
  @override
  VerificationContext validateIntegrity(
    Insertable<Comic> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('file_mtime')) {
      context.handle(
        _fileMtimeMeta,
        fileMtime.isAcceptableOrUnknown(data['file_mtime']!, _fileMtimeMeta),
      );
    } else if (isInserting) {
      context.missing(_fileMtimeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('series')) {
      context.handle(
        _seriesMeta,
        series.isAcceptableOrUnknown(data['series']!, _seriesMeta),
      );
    }
    if (data.containsKey('issue')) {
      context.handle(
        _issueMeta,
        issue.isAcceptableOrUnknown(data['issue']!, _issueMeta),
      );
    }
    if (data.containsKey('volume')) {
      context.handle(
        _volumeMeta,
        volume.isAcceptableOrUnknown(data['volume']!, _volumeMeta),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    }
    if (data.containsKey('publisher')) {
      context.handle(
        _publisherMeta,
        publisher.isAcceptableOrUnknown(data['publisher']!, _publisherMeta),
      );
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('page_count')) {
      context.handle(
        _pageCountMeta,
        pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta),
      );
    }
    if (data.containsKey('writer')) {
      context.handle(
        _writerMeta,
        writer.isAcceptableOrUnknown(data['writer']!, _writerMeta),
      );
    }
    if (data.containsKey('penciller')) {
      context.handle(
        _pencillerMeta,
        penciller.isAcceptableOrUnknown(data['penciller']!, _pencillerMeta),
      );
    }
    if (data.containsKey('inker')) {
      context.handle(
        _inkerMeta,
        inker.isAcceptableOrUnknown(data['inker']!, _inkerMeta),
      );
    }
    if (data.containsKey('colorist')) {
      context.handle(
        _coloristMeta,
        colorist.isAcceptableOrUnknown(data['colorist']!, _coloristMeta),
      );
    }
    if (data.containsKey('letterer')) {
      context.handle(
        _lettererMeta,
        letterer.isAcceptableOrUnknown(data['letterer']!, _lettererMeta),
      );
    }
    if (data.containsKey('editor')) {
      context.handle(
        _editorMeta,
        editor.isAcceptableOrUnknown(data['editor']!, _editorMeta),
      );
    }
    if (data.containsKey('cover_artist')) {
      context.handle(
        _coverArtistMeta,
        coverArtist.isAcceptableOrUnknown(
          data['cover_artist']!,
          _coverArtistMeta,
        ),
      );
    }
    if (data.containsKey('current_page')) {
      context.handle(
        _currentPageMeta,
        currentPage.isAcceptableOrUnknown(
          data['current_page']!,
          _currentPageMeta,
        ),
      );
    }
    if (data.containsKey('last_read')) {
      context.handle(
        _lastReadMeta,
        lastRead.isAcceptableOrUnknown(data['last_read']!, _lastReadMeta),
      );
    }
    if (data.containsKey('source_url')) {
      context.handle(
        _sourceUrlMeta,
        sourceUrl.isAcceptableOrUnknown(data['source_url']!, _sourceUrlMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('manga')) {
      context.handle(
        _mangaMeta,
        manga.isAcceptableOrUnknown(data['manga']!, _mangaMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('imprint')) {
      context.handle(
        _imprintMeta,
        imprint.isAcceptableOrUnknown(data['imprint']!, _imprintMeta),
      );
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    }
    if (data.containsKey('web')) {
      context.handle(
        _webMeta,
        web.isAcceptableOrUnknown(data['web']!, _webMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Comic map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Comic(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      fileMtime: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}file_mtime'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      series: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series'],
      ),
      issue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}issue'],
      ),
      volume: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}volume'],
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}year'],
      ),
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}month'],
      ),
      publisher: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}publisher'],
      ),
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      ),
      pageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_count'],
      ),
      writer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}writer'],
      ),
      penciller: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}penciller'],
      ),
      inker: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inker'],
      ),
      colorist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}colorist'],
      ),
      letterer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}letterer'],
      ),
      editor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}editor'],
      ),
      coverArtist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_artist'],
      ),
      currentPage: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_page'],
      )!,
      lastRead: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}last_read'],
      ),
      sourceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_url'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      manga: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manga'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      imprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}imprint'],
      ),
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      ),
      web: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}web'],
      ),
    );
  }

  @override
  $ComicsTable createAlias(String alias) {
    return $ComicsTable(attachedDatabase, alias);
  }
}

class Comic extends DataClass implements Insertable<Comic> {
  final int id;
  final String filePath;
  final double fileMtime;
  final String? title;
  final String? series;
  final String? issue;
  final String? volume;
  final String? year;
  final String? month;
  final String? publisher;
  final String? summary;
  final int? pageCount;
  final String? writer;
  final String? penciller;
  final String? inker;
  final String? colorist;
  final String? letterer;
  final String? editor;
  final String? coverArtist;
  final int currentPage;
  final double? lastRead;
  final String? sourceUrl;
  final String? status;
  final String? manga;
  final String? notes;
  final String? imprint;
  final String? genre;
  final String? web;
  const Comic({
    required this.id,
    required this.filePath,
    required this.fileMtime,
    this.title,
    this.series,
    this.issue,
    this.volume,
    this.year,
    this.month,
    this.publisher,
    this.summary,
    this.pageCount,
    this.writer,
    this.penciller,
    this.inker,
    this.colorist,
    this.letterer,
    this.editor,
    this.coverArtist,
    required this.currentPage,
    this.lastRead,
    this.sourceUrl,
    this.status,
    this.manga,
    this.notes,
    this.imprint,
    this.genre,
    this.web,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['file_path'] = Variable<String>(filePath);
    map['file_mtime'] = Variable<double>(fileMtime);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || series != null) {
      map['series'] = Variable<String>(series);
    }
    if (!nullToAbsent || issue != null) {
      map['issue'] = Variable<String>(issue);
    }
    if (!nullToAbsent || volume != null) {
      map['volume'] = Variable<String>(volume);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<String>(year);
    }
    if (!nullToAbsent || month != null) {
      map['month'] = Variable<String>(month);
    }
    if (!nullToAbsent || publisher != null) {
      map['publisher'] = Variable<String>(publisher);
    }
    if (!nullToAbsent || summary != null) {
      map['summary'] = Variable<String>(summary);
    }
    if (!nullToAbsent || pageCount != null) {
      map['page_count'] = Variable<int>(pageCount);
    }
    if (!nullToAbsent || writer != null) {
      map['writer'] = Variable<String>(writer);
    }
    if (!nullToAbsent || penciller != null) {
      map['penciller'] = Variable<String>(penciller);
    }
    if (!nullToAbsent || inker != null) {
      map['inker'] = Variable<String>(inker);
    }
    if (!nullToAbsent || colorist != null) {
      map['colorist'] = Variable<String>(colorist);
    }
    if (!nullToAbsent || letterer != null) {
      map['letterer'] = Variable<String>(letterer);
    }
    if (!nullToAbsent || editor != null) {
      map['editor'] = Variable<String>(editor);
    }
    if (!nullToAbsent || coverArtist != null) {
      map['cover_artist'] = Variable<String>(coverArtist);
    }
    map['current_page'] = Variable<int>(currentPage);
    if (!nullToAbsent || lastRead != null) {
      map['last_read'] = Variable<double>(lastRead);
    }
    if (!nullToAbsent || sourceUrl != null) {
      map['source_url'] = Variable<String>(sourceUrl);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || manga != null) {
      map['manga'] = Variable<String>(manga);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || imprint != null) {
      map['imprint'] = Variable<String>(imprint);
    }
    if (!nullToAbsent || genre != null) {
      map['genre'] = Variable<String>(genre);
    }
    if (!nullToAbsent || web != null) {
      map['web'] = Variable<String>(web);
    }
    return map;
  }

  ComicsCompanion toCompanion(bool nullToAbsent) {
    return ComicsCompanion(
      id: Value(id),
      filePath: Value(filePath),
      fileMtime: Value(fileMtime),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      series: series == null && nullToAbsent
          ? const Value.absent()
          : Value(series),
      issue: issue == null && nullToAbsent
          ? const Value.absent()
          : Value(issue),
      volume: volume == null && nullToAbsent
          ? const Value.absent()
          : Value(volume),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      month: month == null && nullToAbsent
          ? const Value.absent()
          : Value(month),
      publisher: publisher == null && nullToAbsent
          ? const Value.absent()
          : Value(publisher),
      summary: summary == null && nullToAbsent
          ? const Value.absent()
          : Value(summary),
      pageCount: pageCount == null && nullToAbsent
          ? const Value.absent()
          : Value(pageCount),
      writer: writer == null && nullToAbsent
          ? const Value.absent()
          : Value(writer),
      penciller: penciller == null && nullToAbsent
          ? const Value.absent()
          : Value(penciller),
      inker: inker == null && nullToAbsent
          ? const Value.absent()
          : Value(inker),
      colorist: colorist == null && nullToAbsent
          ? const Value.absent()
          : Value(colorist),
      letterer: letterer == null && nullToAbsent
          ? const Value.absent()
          : Value(letterer),
      editor: editor == null && nullToAbsent
          ? const Value.absent()
          : Value(editor),
      coverArtist: coverArtist == null && nullToAbsent
          ? const Value.absent()
          : Value(coverArtist),
      currentPage: Value(currentPage),
      lastRead: lastRead == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRead),
      sourceUrl: sourceUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceUrl),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      manga: manga == null && nullToAbsent
          ? const Value.absent()
          : Value(manga),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      imprint: imprint == null && nullToAbsent
          ? const Value.absent()
          : Value(imprint),
      genre: genre == null && nullToAbsent
          ? const Value.absent()
          : Value(genre),
      web: web == null && nullToAbsent ? const Value.absent() : Value(web),
    );
  }

  factory Comic.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Comic(
      id: serializer.fromJson<int>(json['id']),
      filePath: serializer.fromJson<String>(json['filePath']),
      fileMtime: serializer.fromJson<double>(json['fileMtime']),
      title: serializer.fromJson<String?>(json['title']),
      series: serializer.fromJson<String?>(json['series']),
      issue: serializer.fromJson<String?>(json['issue']),
      volume: serializer.fromJson<String?>(json['volume']),
      year: serializer.fromJson<String?>(json['year']),
      month: serializer.fromJson<String?>(json['month']),
      publisher: serializer.fromJson<String?>(json['publisher']),
      summary: serializer.fromJson<String?>(json['summary']),
      pageCount: serializer.fromJson<int?>(json['pageCount']),
      writer: serializer.fromJson<String?>(json['writer']),
      penciller: serializer.fromJson<String?>(json['penciller']),
      inker: serializer.fromJson<String?>(json['inker']),
      colorist: serializer.fromJson<String?>(json['colorist']),
      letterer: serializer.fromJson<String?>(json['letterer']),
      editor: serializer.fromJson<String?>(json['editor']),
      coverArtist: serializer.fromJson<String?>(json['coverArtist']),
      currentPage: serializer.fromJson<int>(json['currentPage']),
      lastRead: serializer.fromJson<double?>(json['lastRead']),
      sourceUrl: serializer.fromJson<String?>(json['sourceUrl']),
      status: serializer.fromJson<String?>(json['status']),
      manga: serializer.fromJson<String?>(json['manga']),
      notes: serializer.fromJson<String?>(json['notes']),
      imprint: serializer.fromJson<String?>(json['imprint']),
      genre: serializer.fromJson<String?>(json['genre']),
      web: serializer.fromJson<String?>(json['web']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'filePath': serializer.toJson<String>(filePath),
      'fileMtime': serializer.toJson<double>(fileMtime),
      'title': serializer.toJson<String?>(title),
      'series': serializer.toJson<String?>(series),
      'issue': serializer.toJson<String?>(issue),
      'volume': serializer.toJson<String?>(volume),
      'year': serializer.toJson<String?>(year),
      'month': serializer.toJson<String?>(month),
      'publisher': serializer.toJson<String?>(publisher),
      'summary': serializer.toJson<String?>(summary),
      'pageCount': serializer.toJson<int?>(pageCount),
      'writer': serializer.toJson<String?>(writer),
      'penciller': serializer.toJson<String?>(penciller),
      'inker': serializer.toJson<String?>(inker),
      'colorist': serializer.toJson<String?>(colorist),
      'letterer': serializer.toJson<String?>(letterer),
      'editor': serializer.toJson<String?>(editor),
      'coverArtist': serializer.toJson<String?>(coverArtist),
      'currentPage': serializer.toJson<int>(currentPage),
      'lastRead': serializer.toJson<double?>(lastRead),
      'sourceUrl': serializer.toJson<String?>(sourceUrl),
      'status': serializer.toJson<String?>(status),
      'manga': serializer.toJson<String?>(manga),
      'notes': serializer.toJson<String?>(notes),
      'imprint': serializer.toJson<String?>(imprint),
      'genre': serializer.toJson<String?>(genre),
      'web': serializer.toJson<String?>(web),
    };
  }

  Comic copyWith({
    int? id,
    String? filePath,
    double? fileMtime,
    Value<String?> title = const Value.absent(),
    Value<String?> series = const Value.absent(),
    Value<String?> issue = const Value.absent(),
    Value<String?> volume = const Value.absent(),
    Value<String?> year = const Value.absent(),
    Value<String?> month = const Value.absent(),
    Value<String?> publisher = const Value.absent(),
    Value<String?> summary = const Value.absent(),
    Value<int?> pageCount = const Value.absent(),
    Value<String?> writer = const Value.absent(),
    Value<String?> penciller = const Value.absent(),
    Value<String?> inker = const Value.absent(),
    Value<String?> colorist = const Value.absent(),
    Value<String?> letterer = const Value.absent(),
    Value<String?> editor = const Value.absent(),
    Value<String?> coverArtist = const Value.absent(),
    int? currentPage,
    Value<double?> lastRead = const Value.absent(),
    Value<String?> sourceUrl = const Value.absent(),
    Value<String?> status = const Value.absent(),
    Value<String?> manga = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> imprint = const Value.absent(),
    Value<String?> genre = const Value.absent(),
    Value<String?> web = const Value.absent(),
  }) => Comic(
    id: id ?? this.id,
    filePath: filePath ?? this.filePath,
    fileMtime: fileMtime ?? this.fileMtime,
    title: title.present ? title.value : this.title,
    series: series.present ? series.value : this.series,
    issue: issue.present ? issue.value : this.issue,
    volume: volume.present ? volume.value : this.volume,
    year: year.present ? year.value : this.year,
    month: month.present ? month.value : this.month,
    publisher: publisher.present ? publisher.value : this.publisher,
    summary: summary.present ? summary.value : this.summary,
    pageCount: pageCount.present ? pageCount.value : this.pageCount,
    writer: writer.present ? writer.value : this.writer,
    penciller: penciller.present ? penciller.value : this.penciller,
    inker: inker.present ? inker.value : this.inker,
    colorist: colorist.present ? colorist.value : this.colorist,
    letterer: letterer.present ? letterer.value : this.letterer,
    editor: editor.present ? editor.value : this.editor,
    coverArtist: coverArtist.present ? coverArtist.value : this.coverArtist,
    currentPage: currentPage ?? this.currentPage,
    lastRead: lastRead.present ? lastRead.value : this.lastRead,
    sourceUrl: sourceUrl.present ? sourceUrl.value : this.sourceUrl,
    status: status.present ? status.value : this.status,
    manga: manga.present ? manga.value : this.manga,
    notes: notes.present ? notes.value : this.notes,
    imprint: imprint.present ? imprint.value : this.imprint,
    genre: genre.present ? genre.value : this.genre,
    web: web.present ? web.value : this.web,
  );
  Comic copyWithCompanion(ComicsCompanion data) {
    return Comic(
      id: data.id.present ? data.id.value : this.id,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      fileMtime: data.fileMtime.present ? data.fileMtime.value : this.fileMtime,
      title: data.title.present ? data.title.value : this.title,
      series: data.series.present ? data.series.value : this.series,
      issue: data.issue.present ? data.issue.value : this.issue,
      volume: data.volume.present ? data.volume.value : this.volume,
      year: data.year.present ? data.year.value : this.year,
      month: data.month.present ? data.month.value : this.month,
      publisher: data.publisher.present ? data.publisher.value : this.publisher,
      summary: data.summary.present ? data.summary.value : this.summary,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      writer: data.writer.present ? data.writer.value : this.writer,
      penciller: data.penciller.present ? data.penciller.value : this.penciller,
      inker: data.inker.present ? data.inker.value : this.inker,
      colorist: data.colorist.present ? data.colorist.value : this.colorist,
      letterer: data.letterer.present ? data.letterer.value : this.letterer,
      editor: data.editor.present ? data.editor.value : this.editor,
      coverArtist: data.coverArtist.present
          ? data.coverArtist.value
          : this.coverArtist,
      currentPage: data.currentPage.present
          ? data.currentPage.value
          : this.currentPage,
      lastRead: data.lastRead.present ? data.lastRead.value : this.lastRead,
      sourceUrl: data.sourceUrl.present ? data.sourceUrl.value : this.sourceUrl,
      status: data.status.present ? data.status.value : this.status,
      manga: data.manga.present ? data.manga.value : this.manga,
      notes: data.notes.present ? data.notes.value : this.notes,
      imprint: data.imprint.present ? data.imprint.value : this.imprint,
      genre: data.genre.present ? data.genre.value : this.genre,
      web: data.web.present ? data.web.value : this.web,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Comic(')
          ..write('id: $id, ')
          ..write('filePath: $filePath, ')
          ..write('fileMtime: $fileMtime, ')
          ..write('title: $title, ')
          ..write('series: $series, ')
          ..write('issue: $issue, ')
          ..write('volume: $volume, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('publisher: $publisher, ')
          ..write('summary: $summary, ')
          ..write('pageCount: $pageCount, ')
          ..write('writer: $writer, ')
          ..write('penciller: $penciller, ')
          ..write('inker: $inker, ')
          ..write('colorist: $colorist, ')
          ..write('letterer: $letterer, ')
          ..write('editor: $editor, ')
          ..write('coverArtist: $coverArtist, ')
          ..write('currentPage: $currentPage, ')
          ..write('lastRead: $lastRead, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('status: $status, ')
          ..write('manga: $manga, ')
          ..write('notes: $notes, ')
          ..write('imprint: $imprint, ')
          ..write('genre: $genre, ')
          ..write('web: $web')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    filePath,
    fileMtime,
    title,
    series,
    issue,
    volume,
    year,
    month,
    publisher,
    summary,
    pageCount,
    writer,
    penciller,
    inker,
    colorist,
    letterer,
    editor,
    coverArtist,
    currentPage,
    lastRead,
    sourceUrl,
    status,
    manga,
    notes,
    imprint,
    genre,
    web,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Comic &&
          other.id == this.id &&
          other.filePath == this.filePath &&
          other.fileMtime == this.fileMtime &&
          other.title == this.title &&
          other.series == this.series &&
          other.issue == this.issue &&
          other.volume == this.volume &&
          other.year == this.year &&
          other.month == this.month &&
          other.publisher == this.publisher &&
          other.summary == this.summary &&
          other.pageCount == this.pageCount &&
          other.writer == this.writer &&
          other.penciller == this.penciller &&
          other.inker == this.inker &&
          other.colorist == this.colorist &&
          other.letterer == this.letterer &&
          other.editor == this.editor &&
          other.coverArtist == this.coverArtist &&
          other.currentPage == this.currentPage &&
          other.lastRead == this.lastRead &&
          other.sourceUrl == this.sourceUrl &&
          other.status == this.status &&
          other.manga == this.manga &&
          other.notes == this.notes &&
          other.imprint == this.imprint &&
          other.genre == this.genre &&
          other.web == this.web);
}

class ComicsCompanion extends UpdateCompanion<Comic> {
  final Value<int> id;
  final Value<String> filePath;
  final Value<double> fileMtime;
  final Value<String?> title;
  final Value<String?> series;
  final Value<String?> issue;
  final Value<String?> volume;
  final Value<String?> year;
  final Value<String?> month;
  final Value<String?> publisher;
  final Value<String?> summary;
  final Value<int?> pageCount;
  final Value<String?> writer;
  final Value<String?> penciller;
  final Value<String?> inker;
  final Value<String?> colorist;
  final Value<String?> letterer;
  final Value<String?> editor;
  final Value<String?> coverArtist;
  final Value<int> currentPage;
  final Value<double?> lastRead;
  final Value<String?> sourceUrl;
  final Value<String?> status;
  final Value<String?> manga;
  final Value<String?> notes;
  final Value<String?> imprint;
  final Value<String?> genre;
  final Value<String?> web;
  const ComicsCompanion({
    this.id = const Value.absent(),
    this.filePath = const Value.absent(),
    this.fileMtime = const Value.absent(),
    this.title = const Value.absent(),
    this.series = const Value.absent(),
    this.issue = const Value.absent(),
    this.volume = const Value.absent(),
    this.year = const Value.absent(),
    this.month = const Value.absent(),
    this.publisher = const Value.absent(),
    this.summary = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.writer = const Value.absent(),
    this.penciller = const Value.absent(),
    this.inker = const Value.absent(),
    this.colorist = const Value.absent(),
    this.letterer = const Value.absent(),
    this.editor = const Value.absent(),
    this.coverArtist = const Value.absent(),
    this.currentPage = const Value.absent(),
    this.lastRead = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.status = const Value.absent(),
    this.manga = const Value.absent(),
    this.notes = const Value.absent(),
    this.imprint = const Value.absent(),
    this.genre = const Value.absent(),
    this.web = const Value.absent(),
  });
  ComicsCompanion.insert({
    this.id = const Value.absent(),
    required String filePath,
    required double fileMtime,
    this.title = const Value.absent(),
    this.series = const Value.absent(),
    this.issue = const Value.absent(),
    this.volume = const Value.absent(),
    this.year = const Value.absent(),
    this.month = const Value.absent(),
    this.publisher = const Value.absent(),
    this.summary = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.writer = const Value.absent(),
    this.penciller = const Value.absent(),
    this.inker = const Value.absent(),
    this.colorist = const Value.absent(),
    this.letterer = const Value.absent(),
    this.editor = const Value.absent(),
    this.coverArtist = const Value.absent(),
    this.currentPage = const Value.absent(),
    this.lastRead = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.status = const Value.absent(),
    this.manga = const Value.absent(),
    this.notes = const Value.absent(),
    this.imprint = const Value.absent(),
    this.genre = const Value.absent(),
    this.web = const Value.absent(),
  }) : filePath = Value(filePath),
       fileMtime = Value(fileMtime);
  static Insertable<Comic> custom({
    Expression<int>? id,
    Expression<String>? filePath,
    Expression<double>? fileMtime,
    Expression<String>? title,
    Expression<String>? series,
    Expression<String>? issue,
    Expression<String>? volume,
    Expression<String>? year,
    Expression<String>? month,
    Expression<String>? publisher,
    Expression<String>? summary,
    Expression<int>? pageCount,
    Expression<String>? writer,
    Expression<String>? penciller,
    Expression<String>? inker,
    Expression<String>? colorist,
    Expression<String>? letterer,
    Expression<String>? editor,
    Expression<String>? coverArtist,
    Expression<int>? currentPage,
    Expression<double>? lastRead,
    Expression<String>? sourceUrl,
    Expression<String>? status,
    Expression<String>? manga,
    Expression<String>? notes,
    Expression<String>? imprint,
    Expression<String>? genre,
    Expression<String>? web,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (filePath != null) 'file_path': filePath,
      if (fileMtime != null) 'file_mtime': fileMtime,
      if (title != null) 'title': title,
      if (series != null) 'series': series,
      if (issue != null) 'issue': issue,
      if (volume != null) 'volume': volume,
      if (year != null) 'year': year,
      if (month != null) 'month': month,
      if (publisher != null) 'publisher': publisher,
      if (summary != null) 'summary': summary,
      if (pageCount != null) 'page_count': pageCount,
      if (writer != null) 'writer': writer,
      if (penciller != null) 'penciller': penciller,
      if (inker != null) 'inker': inker,
      if (colorist != null) 'colorist': colorist,
      if (letterer != null) 'letterer': letterer,
      if (editor != null) 'editor': editor,
      if (coverArtist != null) 'cover_artist': coverArtist,
      if (currentPage != null) 'current_page': currentPage,
      if (lastRead != null) 'last_read': lastRead,
      if (sourceUrl != null) 'source_url': sourceUrl,
      if (status != null) 'status': status,
      if (manga != null) 'manga': manga,
      if (notes != null) 'notes': notes,
      if (imprint != null) 'imprint': imprint,
      if (genre != null) 'genre': genre,
      if (web != null) 'web': web,
    });
  }

  ComicsCompanion copyWith({
    Value<int>? id,
    Value<String>? filePath,
    Value<double>? fileMtime,
    Value<String?>? title,
    Value<String?>? series,
    Value<String?>? issue,
    Value<String?>? volume,
    Value<String?>? year,
    Value<String?>? month,
    Value<String?>? publisher,
    Value<String?>? summary,
    Value<int?>? pageCount,
    Value<String?>? writer,
    Value<String?>? penciller,
    Value<String?>? inker,
    Value<String?>? colorist,
    Value<String?>? letterer,
    Value<String?>? editor,
    Value<String?>? coverArtist,
    Value<int>? currentPage,
    Value<double?>? lastRead,
    Value<String?>? sourceUrl,
    Value<String?>? status,
    Value<String?>? manga,
    Value<String?>? notes,
    Value<String?>? imprint,
    Value<String?>? genre,
    Value<String?>? web,
  }) {
    return ComicsCompanion(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      fileMtime: fileMtime ?? this.fileMtime,
      title: title ?? this.title,
      series: series ?? this.series,
      issue: issue ?? this.issue,
      volume: volume ?? this.volume,
      year: year ?? this.year,
      month: month ?? this.month,
      publisher: publisher ?? this.publisher,
      summary: summary ?? this.summary,
      pageCount: pageCount ?? this.pageCount,
      writer: writer ?? this.writer,
      penciller: penciller ?? this.penciller,
      inker: inker ?? this.inker,
      colorist: colorist ?? this.colorist,
      letterer: letterer ?? this.letterer,
      editor: editor ?? this.editor,
      coverArtist: coverArtist ?? this.coverArtist,
      currentPage: currentPage ?? this.currentPage,
      lastRead: lastRead ?? this.lastRead,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      status: status ?? this.status,
      manga: manga ?? this.manga,
      notes: notes ?? this.notes,
      imprint: imprint ?? this.imprint,
      genre: genre ?? this.genre,
      web: web ?? this.web,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (fileMtime.present) {
      map['file_mtime'] = Variable<double>(fileMtime.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (series.present) {
      map['series'] = Variable<String>(series.value);
    }
    if (issue.present) {
      map['issue'] = Variable<String>(issue.value);
    }
    if (volume.present) {
      map['volume'] = Variable<String>(volume.value);
    }
    if (year.present) {
      map['year'] = Variable<String>(year.value);
    }
    if (month.present) {
      map['month'] = Variable<String>(month.value);
    }
    if (publisher.present) {
      map['publisher'] = Variable<String>(publisher.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (writer.present) {
      map['writer'] = Variable<String>(writer.value);
    }
    if (penciller.present) {
      map['penciller'] = Variable<String>(penciller.value);
    }
    if (inker.present) {
      map['inker'] = Variable<String>(inker.value);
    }
    if (colorist.present) {
      map['colorist'] = Variable<String>(colorist.value);
    }
    if (letterer.present) {
      map['letterer'] = Variable<String>(letterer.value);
    }
    if (editor.present) {
      map['editor'] = Variable<String>(editor.value);
    }
    if (coverArtist.present) {
      map['cover_artist'] = Variable<String>(coverArtist.value);
    }
    if (currentPage.present) {
      map['current_page'] = Variable<int>(currentPage.value);
    }
    if (lastRead.present) {
      map['last_read'] = Variable<double>(lastRead.value);
    }
    if (sourceUrl.present) {
      map['source_url'] = Variable<String>(sourceUrl.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (manga.present) {
      map['manga'] = Variable<String>(manga.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (imprint.present) {
      map['imprint'] = Variable<String>(imprint.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (web.present) {
      map['web'] = Variable<String>(web.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ComicsCompanion(')
          ..write('id: $id, ')
          ..write('filePath: $filePath, ')
          ..write('fileMtime: $fileMtime, ')
          ..write('title: $title, ')
          ..write('series: $series, ')
          ..write('issue: $issue, ')
          ..write('volume: $volume, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('publisher: $publisher, ')
          ..write('summary: $summary, ')
          ..write('pageCount: $pageCount, ')
          ..write('writer: $writer, ')
          ..write('penciller: $penciller, ')
          ..write('inker: $inker, ')
          ..write('colorist: $colorist, ')
          ..write('letterer: $letterer, ')
          ..write('editor: $editor, ')
          ..write('coverArtist: $coverArtist, ')
          ..write('currentPage: $currentPage, ')
          ..write('lastRead: $lastRead, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('status: $status, ')
          ..write('manga: $manga, ')
          ..write('notes: $notes, ')
          ..write('imprint: $imprint, ')
          ..write('genre: $genre, ')
          ..write('web: $web')
          ..write(')'))
        .toString();
  }
}

class $FeedsTable extends Feeds with TableInfo<$FeedsTable, Feed> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeedsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authTypeMeta = const VerificationMeta(
    'authType',
  );
  @override
  late final GeneratedColumn<String> authType = GeneratedColumn<String>(
    'auth_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _passwordMeta = const VerificationMeta(
    'password',
  );
  @override
  late final GeneratedColumn<String> password = GeneratedColumn<String>(
    'password',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bearerTokenMeta = const VerificationMeta(
    'bearerToken',
  );
  @override
  late final GeneratedColumn<String> bearerToken = GeneratedColumn<String>(
    'bearer_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _apiKeyMeta = const VerificationMeta('apiKey');
  @override
  late final GeneratedColumn<String> apiKey = GeneratedColumn<String>(
    'api_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconUrlMeta = const VerificationMeta(
    'iconUrl',
  );
  @override
  late final GeneratedColumn<String> iconUrl = GeneratedColumn<String>(
    'icon_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _verifySslMeta = const VerificationMeta(
    'verifySsl',
  );
  @override
  late final GeneratedColumn<bool> verifySsl = GeneratedColumn<bool>(
    'verify_ssl',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("verify_ssl" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _pagingModeMeta = const VerificationMeta(
    'pagingMode',
  );
  @override
  late final GeneratedColumn<String> pagingMode = GeneratedColumn<String>(
    'paging_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('scrolled'),
  );
  static const VerificationMeta _skipDetailViewMeta = const VerificationMeta(
    'skipDetailView',
  );
  @override
  late final GeneratedColumn<bool> skipDetailView = GeneratedColumn<bool>(
    'skip_detail_view',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("skip_detail_view" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _searchHistoryMeta = const VerificationMeta(
    'searchHistory',
  );
  @override
  late final GeneratedColumn<String> searchHistory = GeneratedColumn<String>(
    'search_history',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(kEmptyJsonList),
  );
  static const VerificationMeta _pinnedSearchesMeta = const VerificationMeta(
    'pinnedSearches',
  );
  @override
  late final GeneratedColumn<String> pinnedSearches = GeneratedColumn<String>(
    'pinned_searches',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(kEmptyJsonList),
  );
  static const VerificationMeta _customHeadersMeta = const VerificationMeta(
    'customHeaders',
  );
  @override
  late final GeneratedColumn<String> customHeaders = GeneratedColumn<String>(
    'custom_headers',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(kEmptyJsonObject),
  );
  static const VerificationMeta _collapsedGroupsMeta = const VerificationMeta(
    'collapsedGroups',
  );
  @override
  late final GeneratedColumn<String> collapsedGroups = GeneratedColumn<String>(
    'collapsed_groups',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(kEmptyJsonList),
  );
  static const VerificationMeta _labelFocusMeta = const VerificationMeta(
    'labelFocus',
  );
  @override
  late final GeneratedColumn<String> labelFocus = GeneratedColumn<String>(
    'label_focus',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(kLabelFocusSent),
  );
  static const VerificationMeta _feedKindMeta = const VerificationMeta(
    'feedKind',
  );
  @override
  late final GeneratedColumn<String> feedKind = GeneratedColumn<String>(
    'feed_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _layoutMeta = const VerificationMeta('layout');
  @override
  late final GeneratedColumn<String> layout = GeneratedColumn<String>(
    'layout',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(kCatalogLayoutMixed),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    url,
    authType,
    username,
    password,
    bearerToken,
    apiKey,
    iconUrl,
    verifySsl,
    pagingMode,
    skipDetailView,
    searchHistory,
    pinnedSearches,
    customHeaders,
    collapsedGroups,
    labelFocus,
    feedKind,
    layout,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feeds';
  @override
  VerificationContext validateIntegrity(
    Insertable<Feed> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('auth_type')) {
      context.handle(
        _authTypeMeta,
        authType.isAcceptableOrUnknown(data['auth_type']!, _authTypeMeta),
      );
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    }
    if (data.containsKey('password')) {
      context.handle(
        _passwordMeta,
        password.isAcceptableOrUnknown(data['password']!, _passwordMeta),
      );
    }
    if (data.containsKey('bearer_token')) {
      context.handle(
        _bearerTokenMeta,
        bearerToken.isAcceptableOrUnknown(
          data['bearer_token']!,
          _bearerTokenMeta,
        ),
      );
    }
    if (data.containsKey('api_key')) {
      context.handle(
        _apiKeyMeta,
        apiKey.isAcceptableOrUnknown(data['api_key']!, _apiKeyMeta),
      );
    }
    if (data.containsKey('icon_url')) {
      context.handle(
        _iconUrlMeta,
        iconUrl.isAcceptableOrUnknown(data['icon_url']!, _iconUrlMeta),
      );
    }
    if (data.containsKey('verify_ssl')) {
      context.handle(
        _verifySslMeta,
        verifySsl.isAcceptableOrUnknown(data['verify_ssl']!, _verifySslMeta),
      );
    }
    if (data.containsKey('paging_mode')) {
      context.handle(
        _pagingModeMeta,
        pagingMode.isAcceptableOrUnknown(data['paging_mode']!, _pagingModeMeta),
      );
    }
    if (data.containsKey('skip_detail_view')) {
      context.handle(
        _skipDetailViewMeta,
        skipDetailView.isAcceptableOrUnknown(
          data['skip_detail_view']!,
          _skipDetailViewMeta,
        ),
      );
    }
    if (data.containsKey('search_history')) {
      context.handle(
        _searchHistoryMeta,
        searchHistory.isAcceptableOrUnknown(
          data['search_history']!,
          _searchHistoryMeta,
        ),
      );
    }
    if (data.containsKey('pinned_searches')) {
      context.handle(
        _pinnedSearchesMeta,
        pinnedSearches.isAcceptableOrUnknown(
          data['pinned_searches']!,
          _pinnedSearchesMeta,
        ),
      );
    }
    if (data.containsKey('custom_headers')) {
      context.handle(
        _customHeadersMeta,
        customHeaders.isAcceptableOrUnknown(
          data['custom_headers']!,
          _customHeadersMeta,
        ),
      );
    }
    if (data.containsKey('collapsed_groups')) {
      context.handle(
        _collapsedGroupsMeta,
        collapsedGroups.isAcceptableOrUnknown(
          data['collapsed_groups']!,
          _collapsedGroupsMeta,
        ),
      );
    }
    if (data.containsKey('label_focus')) {
      context.handle(
        _labelFocusMeta,
        labelFocus.isAcceptableOrUnknown(data['label_focus']!, _labelFocusMeta),
      );
    }
    if (data.containsKey('feed_kind')) {
      context.handle(
        _feedKindMeta,
        feedKind.isAcceptableOrUnknown(data['feed_kind']!, _feedKindMeta),
      );
    }
    if (data.containsKey('layout')) {
      context.handle(
        _layoutMeta,
        layout.isAcceptableOrUnknown(data['layout']!, _layoutMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Feed map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Feed(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      authType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auth_type'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      ),
      password: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}password'],
      ),
      bearerToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bearer_token'],
      ),
      apiKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}api_key'],
      ),
      iconUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_url'],
      ),
      verifySsl: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}verify_ssl'],
      )!,
      pagingMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paging_mode'],
      )!,
      skipDetailView: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}skip_detail_view'],
      )!,
      searchHistory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_history'],
      )!,
      pinnedSearches: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pinned_searches'],
      )!,
      customHeaders: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_headers'],
      )!,
      collapsedGroups: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collapsed_groups'],
      )!,
      labelFocus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_focus'],
      )!,
      feedKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_kind'],
      ),
      layout: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}layout'],
      )!,
    );
  }

  @override
  $FeedsTable createAlias(String alias) {
    return $FeedsTable(attachedDatabase, alias);
  }
}

class Feed extends DataClass implements Insertable<Feed> {
  final String id;
  final String name;
  final String url;
  final String authType;
  final String? username;
  final String? password;
  final String? bearerToken;
  final String? apiKey;
  final String? iconUrl;
  final bool verifySsl;
  final String pagingMode;
  final bool skipDetailView;

  /// Python search_history and pinned_searches: JSON lists of queries,
  /// newest search first (schema 2).
  final String searchHistory;
  final String pinnedSearches;

  /// Python custom_headers: a JSON object of headers sent with every
  /// request to the catalog (schema 3).
  final String customHeaders;

  /// The names of groups shown collapsed on every page of the catalog
  /// (a group it repeats on each): a JSON list (schema 4).
  final String collapsedGroups;

  /// What a book's title leads with: the server's title as sent, or its
  /// series and number (kLabelFocusSent, kLabelFocusSeries; schema 5).
  final String labelFocus;

  /// The kind of feed the catalog answered with last (kFeedKindOpds2,
  /// kFeedKindOpds12); null until one of its pages loads or it is tested
  /// (schema 6).
  final String? feedKind;

  /// How the catalog's sections are laid out: cards, navigation as lists
  /// (OPDS 2), or all lists (kCatalogLayoutCards, kCatalogLayoutMixed,
  /// kCatalogLayoutLists; schema 7).
  final String layout;
  const Feed({
    required this.id,
    required this.name,
    required this.url,
    required this.authType,
    this.username,
    this.password,
    this.bearerToken,
    this.apiKey,
    this.iconUrl,
    required this.verifySsl,
    required this.pagingMode,
    required this.skipDetailView,
    required this.searchHistory,
    required this.pinnedSearches,
    required this.customHeaders,
    required this.collapsedGroups,
    required this.labelFocus,
    this.feedKind,
    required this.layout,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['url'] = Variable<String>(url);
    map['auth_type'] = Variable<String>(authType);
    if (!nullToAbsent || username != null) {
      map['username'] = Variable<String>(username);
    }
    if (!nullToAbsent || password != null) {
      map['password'] = Variable<String>(password);
    }
    if (!nullToAbsent || bearerToken != null) {
      map['bearer_token'] = Variable<String>(bearerToken);
    }
    if (!nullToAbsent || apiKey != null) {
      map['api_key'] = Variable<String>(apiKey);
    }
    if (!nullToAbsent || iconUrl != null) {
      map['icon_url'] = Variable<String>(iconUrl);
    }
    map['verify_ssl'] = Variable<bool>(verifySsl);
    map['paging_mode'] = Variable<String>(pagingMode);
    map['skip_detail_view'] = Variable<bool>(skipDetailView);
    map['search_history'] = Variable<String>(searchHistory);
    map['pinned_searches'] = Variable<String>(pinnedSearches);
    map['custom_headers'] = Variable<String>(customHeaders);
    map['collapsed_groups'] = Variable<String>(collapsedGroups);
    map['label_focus'] = Variable<String>(labelFocus);
    if (!nullToAbsent || feedKind != null) {
      map['feed_kind'] = Variable<String>(feedKind);
    }
    map['layout'] = Variable<String>(layout);
    return map;
  }

  FeedsCompanion toCompanion(bool nullToAbsent) {
    return FeedsCompanion(
      id: Value(id),
      name: Value(name),
      url: Value(url),
      authType: Value(authType),
      username: username == null && nullToAbsent
          ? const Value.absent()
          : Value(username),
      password: password == null && nullToAbsent
          ? const Value.absent()
          : Value(password),
      bearerToken: bearerToken == null && nullToAbsent
          ? const Value.absent()
          : Value(bearerToken),
      apiKey: apiKey == null && nullToAbsent
          ? const Value.absent()
          : Value(apiKey),
      iconUrl: iconUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(iconUrl),
      verifySsl: Value(verifySsl),
      pagingMode: Value(pagingMode),
      skipDetailView: Value(skipDetailView),
      searchHistory: Value(searchHistory),
      pinnedSearches: Value(pinnedSearches),
      customHeaders: Value(customHeaders),
      collapsedGroups: Value(collapsedGroups),
      labelFocus: Value(labelFocus),
      feedKind: feedKind == null && nullToAbsent
          ? const Value.absent()
          : Value(feedKind),
      layout: Value(layout),
    );
  }

  factory Feed.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Feed(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      url: serializer.fromJson<String>(json['url']),
      authType: serializer.fromJson<String>(json['authType']),
      username: serializer.fromJson<String?>(json['username']),
      password: serializer.fromJson<String?>(json['password']),
      bearerToken: serializer.fromJson<String?>(json['bearerToken']),
      apiKey: serializer.fromJson<String?>(json['apiKey']),
      iconUrl: serializer.fromJson<String?>(json['iconUrl']),
      verifySsl: serializer.fromJson<bool>(json['verifySsl']),
      pagingMode: serializer.fromJson<String>(json['pagingMode']),
      skipDetailView: serializer.fromJson<bool>(json['skipDetailView']),
      searchHistory: serializer.fromJson<String>(json['searchHistory']),
      pinnedSearches: serializer.fromJson<String>(json['pinnedSearches']),
      customHeaders: serializer.fromJson<String>(json['customHeaders']),
      collapsedGroups: serializer.fromJson<String>(json['collapsedGroups']),
      labelFocus: serializer.fromJson<String>(json['labelFocus']),
      feedKind: serializer.fromJson<String?>(json['feedKind']),
      layout: serializer.fromJson<String>(json['layout']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'url': serializer.toJson<String>(url),
      'authType': serializer.toJson<String>(authType),
      'username': serializer.toJson<String?>(username),
      'password': serializer.toJson<String?>(password),
      'bearerToken': serializer.toJson<String?>(bearerToken),
      'apiKey': serializer.toJson<String?>(apiKey),
      'iconUrl': serializer.toJson<String?>(iconUrl),
      'verifySsl': serializer.toJson<bool>(verifySsl),
      'pagingMode': serializer.toJson<String>(pagingMode),
      'skipDetailView': serializer.toJson<bool>(skipDetailView),
      'searchHistory': serializer.toJson<String>(searchHistory),
      'pinnedSearches': serializer.toJson<String>(pinnedSearches),
      'customHeaders': serializer.toJson<String>(customHeaders),
      'collapsedGroups': serializer.toJson<String>(collapsedGroups),
      'labelFocus': serializer.toJson<String>(labelFocus),
      'feedKind': serializer.toJson<String?>(feedKind),
      'layout': serializer.toJson<String>(layout),
    };
  }

  Feed copyWith({
    String? id,
    String? name,
    String? url,
    String? authType,
    Value<String?> username = const Value.absent(),
    Value<String?> password = const Value.absent(),
    Value<String?> bearerToken = const Value.absent(),
    Value<String?> apiKey = const Value.absent(),
    Value<String?> iconUrl = const Value.absent(),
    bool? verifySsl,
    String? pagingMode,
    bool? skipDetailView,
    String? searchHistory,
    String? pinnedSearches,
    String? customHeaders,
    String? collapsedGroups,
    String? labelFocus,
    Value<String?> feedKind = const Value.absent(),
    String? layout,
  }) => Feed(
    id: id ?? this.id,
    name: name ?? this.name,
    url: url ?? this.url,
    authType: authType ?? this.authType,
    username: username.present ? username.value : this.username,
    password: password.present ? password.value : this.password,
    bearerToken: bearerToken.present ? bearerToken.value : this.bearerToken,
    apiKey: apiKey.present ? apiKey.value : this.apiKey,
    iconUrl: iconUrl.present ? iconUrl.value : this.iconUrl,
    verifySsl: verifySsl ?? this.verifySsl,
    pagingMode: pagingMode ?? this.pagingMode,
    skipDetailView: skipDetailView ?? this.skipDetailView,
    searchHistory: searchHistory ?? this.searchHistory,
    pinnedSearches: pinnedSearches ?? this.pinnedSearches,
    customHeaders: customHeaders ?? this.customHeaders,
    collapsedGroups: collapsedGroups ?? this.collapsedGroups,
    labelFocus: labelFocus ?? this.labelFocus,
    feedKind: feedKind.present ? feedKind.value : this.feedKind,
    layout: layout ?? this.layout,
  );
  Feed copyWithCompanion(FeedsCompanion data) {
    return Feed(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      url: data.url.present ? data.url.value : this.url,
      authType: data.authType.present ? data.authType.value : this.authType,
      username: data.username.present ? data.username.value : this.username,
      password: data.password.present ? data.password.value : this.password,
      bearerToken: data.bearerToken.present
          ? data.bearerToken.value
          : this.bearerToken,
      apiKey: data.apiKey.present ? data.apiKey.value : this.apiKey,
      iconUrl: data.iconUrl.present ? data.iconUrl.value : this.iconUrl,
      verifySsl: data.verifySsl.present ? data.verifySsl.value : this.verifySsl,
      pagingMode: data.pagingMode.present
          ? data.pagingMode.value
          : this.pagingMode,
      skipDetailView: data.skipDetailView.present
          ? data.skipDetailView.value
          : this.skipDetailView,
      searchHistory: data.searchHistory.present
          ? data.searchHistory.value
          : this.searchHistory,
      pinnedSearches: data.pinnedSearches.present
          ? data.pinnedSearches.value
          : this.pinnedSearches,
      customHeaders: data.customHeaders.present
          ? data.customHeaders.value
          : this.customHeaders,
      collapsedGroups: data.collapsedGroups.present
          ? data.collapsedGroups.value
          : this.collapsedGroups,
      labelFocus: data.labelFocus.present
          ? data.labelFocus.value
          : this.labelFocus,
      feedKind: data.feedKind.present ? data.feedKind.value : this.feedKind,
      layout: data.layout.present ? data.layout.value : this.layout,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Feed(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('authType: $authType, ')
          ..write('username: $username, ')
          ..write('password: $password, ')
          ..write('bearerToken: $bearerToken, ')
          ..write('apiKey: $apiKey, ')
          ..write('iconUrl: $iconUrl, ')
          ..write('verifySsl: $verifySsl, ')
          ..write('pagingMode: $pagingMode, ')
          ..write('skipDetailView: $skipDetailView, ')
          ..write('searchHistory: $searchHistory, ')
          ..write('pinnedSearches: $pinnedSearches, ')
          ..write('customHeaders: $customHeaders, ')
          ..write('collapsedGroups: $collapsedGroups, ')
          ..write('labelFocus: $labelFocus, ')
          ..write('feedKind: $feedKind, ')
          ..write('layout: $layout')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    url,
    authType,
    username,
    password,
    bearerToken,
    apiKey,
    iconUrl,
    verifySsl,
    pagingMode,
    skipDetailView,
    searchHistory,
    pinnedSearches,
    customHeaders,
    collapsedGroups,
    labelFocus,
    feedKind,
    layout,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Feed &&
          other.id == this.id &&
          other.name == this.name &&
          other.url == this.url &&
          other.authType == this.authType &&
          other.username == this.username &&
          other.password == this.password &&
          other.bearerToken == this.bearerToken &&
          other.apiKey == this.apiKey &&
          other.iconUrl == this.iconUrl &&
          other.verifySsl == this.verifySsl &&
          other.pagingMode == this.pagingMode &&
          other.skipDetailView == this.skipDetailView &&
          other.searchHistory == this.searchHistory &&
          other.pinnedSearches == this.pinnedSearches &&
          other.customHeaders == this.customHeaders &&
          other.collapsedGroups == this.collapsedGroups &&
          other.labelFocus == this.labelFocus &&
          other.feedKind == this.feedKind &&
          other.layout == this.layout);
}

class FeedsCompanion extends UpdateCompanion<Feed> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> url;
  final Value<String> authType;
  final Value<String?> username;
  final Value<String?> password;
  final Value<String?> bearerToken;
  final Value<String?> apiKey;
  final Value<String?> iconUrl;
  final Value<bool> verifySsl;
  final Value<String> pagingMode;
  final Value<bool> skipDetailView;
  final Value<String> searchHistory;
  final Value<String> pinnedSearches;
  final Value<String> customHeaders;
  final Value<String> collapsedGroups;
  final Value<String> labelFocus;
  final Value<String?> feedKind;
  final Value<String> layout;
  final Value<int> rowid;
  const FeedsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.url = const Value.absent(),
    this.authType = const Value.absent(),
    this.username = const Value.absent(),
    this.password = const Value.absent(),
    this.bearerToken = const Value.absent(),
    this.apiKey = const Value.absent(),
    this.iconUrl = const Value.absent(),
    this.verifySsl = const Value.absent(),
    this.pagingMode = const Value.absent(),
    this.skipDetailView = const Value.absent(),
    this.searchHistory = const Value.absent(),
    this.pinnedSearches = const Value.absent(),
    this.customHeaders = const Value.absent(),
    this.collapsedGroups = const Value.absent(),
    this.labelFocus = const Value.absent(),
    this.feedKind = const Value.absent(),
    this.layout = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FeedsCompanion.insert({
    required String id,
    required String name,
    required String url,
    this.authType = const Value.absent(),
    this.username = const Value.absent(),
    this.password = const Value.absent(),
    this.bearerToken = const Value.absent(),
    this.apiKey = const Value.absent(),
    this.iconUrl = const Value.absent(),
    this.verifySsl = const Value.absent(),
    this.pagingMode = const Value.absent(),
    this.skipDetailView = const Value.absent(),
    this.searchHistory = const Value.absent(),
    this.pinnedSearches = const Value.absent(),
    this.customHeaders = const Value.absent(),
    this.collapsedGroups = const Value.absent(),
    this.labelFocus = const Value.absent(),
    this.feedKind = const Value.absent(),
    this.layout = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       url = Value(url);
  static Insertable<Feed> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? url,
    Expression<String>? authType,
    Expression<String>? username,
    Expression<String>? password,
    Expression<String>? bearerToken,
    Expression<String>? apiKey,
    Expression<String>? iconUrl,
    Expression<bool>? verifySsl,
    Expression<String>? pagingMode,
    Expression<bool>? skipDetailView,
    Expression<String>? searchHistory,
    Expression<String>? pinnedSearches,
    Expression<String>? customHeaders,
    Expression<String>? collapsedGroups,
    Expression<String>? labelFocus,
    Expression<String>? feedKind,
    Expression<String>? layout,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (url != null) 'url': url,
      if (authType != null) 'auth_type': authType,
      if (username != null) 'username': username,
      if (password != null) 'password': password,
      if (bearerToken != null) 'bearer_token': bearerToken,
      if (apiKey != null) 'api_key': apiKey,
      if (iconUrl != null) 'icon_url': iconUrl,
      if (verifySsl != null) 'verify_ssl': verifySsl,
      if (pagingMode != null) 'paging_mode': pagingMode,
      if (skipDetailView != null) 'skip_detail_view': skipDetailView,
      if (searchHistory != null) 'search_history': searchHistory,
      if (pinnedSearches != null) 'pinned_searches': pinnedSearches,
      if (customHeaders != null) 'custom_headers': customHeaders,
      if (collapsedGroups != null) 'collapsed_groups': collapsedGroups,
      if (labelFocus != null) 'label_focus': labelFocus,
      if (feedKind != null) 'feed_kind': feedKind,
      if (layout != null) 'layout': layout,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FeedsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? url,
    Value<String>? authType,
    Value<String?>? username,
    Value<String?>? password,
    Value<String?>? bearerToken,
    Value<String?>? apiKey,
    Value<String?>? iconUrl,
    Value<bool>? verifySsl,
    Value<String>? pagingMode,
    Value<bool>? skipDetailView,
    Value<String>? searchHistory,
    Value<String>? pinnedSearches,
    Value<String>? customHeaders,
    Value<String>? collapsedGroups,
    Value<String>? labelFocus,
    Value<String?>? feedKind,
    Value<String>? layout,
    Value<int>? rowid,
  }) {
    return FeedsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      authType: authType ?? this.authType,
      username: username ?? this.username,
      password: password ?? this.password,
      bearerToken: bearerToken ?? this.bearerToken,
      apiKey: apiKey ?? this.apiKey,
      iconUrl: iconUrl ?? this.iconUrl,
      verifySsl: verifySsl ?? this.verifySsl,
      pagingMode: pagingMode ?? this.pagingMode,
      skipDetailView: skipDetailView ?? this.skipDetailView,
      searchHistory: searchHistory ?? this.searchHistory,
      pinnedSearches: pinnedSearches ?? this.pinnedSearches,
      customHeaders: customHeaders ?? this.customHeaders,
      collapsedGroups: collapsedGroups ?? this.collapsedGroups,
      labelFocus: labelFocus ?? this.labelFocus,
      feedKind: feedKind ?? this.feedKind,
      layout: layout ?? this.layout,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (authType.present) {
      map['auth_type'] = Variable<String>(authType.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (password.present) {
      map['password'] = Variable<String>(password.value);
    }
    if (bearerToken.present) {
      map['bearer_token'] = Variable<String>(bearerToken.value);
    }
    if (apiKey.present) {
      map['api_key'] = Variable<String>(apiKey.value);
    }
    if (iconUrl.present) {
      map['icon_url'] = Variable<String>(iconUrl.value);
    }
    if (verifySsl.present) {
      map['verify_ssl'] = Variable<bool>(verifySsl.value);
    }
    if (pagingMode.present) {
      map['paging_mode'] = Variable<String>(pagingMode.value);
    }
    if (skipDetailView.present) {
      map['skip_detail_view'] = Variable<bool>(skipDetailView.value);
    }
    if (searchHistory.present) {
      map['search_history'] = Variable<String>(searchHistory.value);
    }
    if (pinnedSearches.present) {
      map['pinned_searches'] = Variable<String>(pinnedSearches.value);
    }
    if (customHeaders.present) {
      map['custom_headers'] = Variable<String>(customHeaders.value);
    }
    if (collapsedGroups.present) {
      map['collapsed_groups'] = Variable<String>(collapsedGroups.value);
    }
    if (labelFocus.present) {
      map['label_focus'] = Variable<String>(labelFocus.value);
    }
    if (feedKind.present) {
      map['feed_kind'] = Variable<String>(feedKind.value);
    }
    if (layout.present) {
      map['layout'] = Variable<String>(layout.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FeedsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('authType: $authType, ')
          ..write('username: $username, ')
          ..write('password: $password, ')
          ..write('bearerToken: $bearerToken, ')
          ..write('apiKey: $apiKey, ')
          ..write('iconUrl: $iconUrl, ')
          ..write('verifySsl: $verifySsl, ')
          ..write('pagingMode: $pagingMode, ')
          ..write('skipDetailView: $skipDetailView, ')
          ..write('searchHistory: $searchHistory, ')
          ..write('pinnedSearches: $pinnedSearches, ')
          ..write('customHeaders: $customHeaders, ')
          ..write('collapsedGroups: $collapsedGroups, ')
          ..write('labelFocus: $labelFocus, ')
          ..write('feedKind: $feedKind, ')
          ..write('layout: $layout, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ComicsTable comics = $ComicsTable(this);
  late final $FeedsTable feeds = $FeedsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [comics, feeds];
}

typedef $$ComicsTableCreateCompanionBuilder =
    ComicsCompanion Function({
      Value<int> id,
      required String filePath,
      required double fileMtime,
      Value<String?> title,
      Value<String?> series,
      Value<String?> issue,
      Value<String?> volume,
      Value<String?> year,
      Value<String?> month,
      Value<String?> publisher,
      Value<String?> summary,
      Value<int?> pageCount,
      Value<String?> writer,
      Value<String?> penciller,
      Value<String?> inker,
      Value<String?> colorist,
      Value<String?> letterer,
      Value<String?> editor,
      Value<String?> coverArtist,
      Value<int> currentPage,
      Value<double?> lastRead,
      Value<String?> sourceUrl,
      Value<String?> status,
      Value<String?> manga,
      Value<String?> notes,
      Value<String?> imprint,
      Value<String?> genre,
      Value<String?> web,
    });
typedef $$ComicsTableUpdateCompanionBuilder =
    ComicsCompanion Function({
      Value<int> id,
      Value<String> filePath,
      Value<double> fileMtime,
      Value<String?> title,
      Value<String?> series,
      Value<String?> issue,
      Value<String?> volume,
      Value<String?> year,
      Value<String?> month,
      Value<String?> publisher,
      Value<String?> summary,
      Value<int?> pageCount,
      Value<String?> writer,
      Value<String?> penciller,
      Value<String?> inker,
      Value<String?> colorist,
      Value<String?> letterer,
      Value<String?> editor,
      Value<String?> coverArtist,
      Value<int> currentPage,
      Value<double?> lastRead,
      Value<String?> sourceUrl,
      Value<String?> status,
      Value<String?> manga,
      Value<String?> notes,
      Value<String?> imprint,
      Value<String?> genre,
      Value<String?> web,
    });

class $$ComicsTableFilterComposer
    extends Composer<_$AppDatabase, $ComicsTable> {
  $$ComicsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fileMtime => $composableBuilder(
    column: $table.fileMtime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get issue => $composableBuilder(
    column: $table.issue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get volume => $composableBuilder(
    column: $table.volume,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get penciller => $composableBuilder(
    column: $table.penciller,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inker => $composableBuilder(
    column: $table.inker,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorist => $composableBuilder(
    column: $table.colorist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get letterer => $composableBuilder(
    column: $table.letterer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editor => $composableBuilder(
    column: $table.editor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverArtist => $composableBuilder(
    column: $table.coverArtist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentPage => $composableBuilder(
    column: $table.currentPage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lastRead => $composableBuilder(
    column: $table.lastRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manga => $composableBuilder(
    column: $table.manga,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imprint => $composableBuilder(
    column: $table.imprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get web => $composableBuilder(
    column: $table.web,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ComicsTableOrderingComposer
    extends Composer<_$AppDatabase, $ComicsTable> {
  $$ComicsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fileMtime => $composableBuilder(
    column: $table.fileMtime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get issue => $composableBuilder(
    column: $table.issue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get volume => $composableBuilder(
    column: $table.volume,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get penciller => $composableBuilder(
    column: $table.penciller,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inker => $composableBuilder(
    column: $table.inker,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorist => $composableBuilder(
    column: $table.colorist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get letterer => $composableBuilder(
    column: $table.letterer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editor => $composableBuilder(
    column: $table.editor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverArtist => $composableBuilder(
    column: $table.coverArtist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentPage => $composableBuilder(
    column: $table.currentPage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lastRead => $composableBuilder(
    column: $table.lastRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manga => $composableBuilder(
    column: $table.manga,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imprint => $composableBuilder(
    column: $table.imprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get web => $composableBuilder(
    column: $table.web,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ComicsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ComicsTable> {
  $$ComicsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<double> get fileMtime =>
      $composableBuilder(column: $table.fileMtime, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get series =>
      $composableBuilder(column: $table.series, builder: (column) => column);

  GeneratedColumn<String> get issue =>
      $composableBuilder(column: $table.issue, builder: (column) => column);

  GeneratedColumn<String> get volume =>
      $composableBuilder(column: $table.volume, builder: (column) => column);

  GeneratedColumn<String> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<String> get publisher =>
      $composableBuilder(column: $table.publisher, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<String> get writer =>
      $composableBuilder(column: $table.writer, builder: (column) => column);

  GeneratedColumn<String> get penciller =>
      $composableBuilder(column: $table.penciller, builder: (column) => column);

  GeneratedColumn<String> get inker =>
      $composableBuilder(column: $table.inker, builder: (column) => column);

  GeneratedColumn<String> get colorist =>
      $composableBuilder(column: $table.colorist, builder: (column) => column);

  GeneratedColumn<String> get letterer =>
      $composableBuilder(column: $table.letterer, builder: (column) => column);

  GeneratedColumn<String> get editor =>
      $composableBuilder(column: $table.editor, builder: (column) => column);

  GeneratedColumn<String> get coverArtist => $composableBuilder(
    column: $table.coverArtist,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentPage => $composableBuilder(
    column: $table.currentPage,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lastRead =>
      $composableBuilder(column: $table.lastRead, builder: (column) => column);

  GeneratedColumn<String> get sourceUrl =>
      $composableBuilder(column: $table.sourceUrl, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get manga =>
      $composableBuilder(column: $table.manga, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get imprint =>
      $composableBuilder(column: $table.imprint, builder: (column) => column);

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<String> get web =>
      $composableBuilder(column: $table.web, builder: (column) => column);
}

class $$ComicsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ComicsTable,
          Comic,
          $$ComicsTableFilterComposer,
          $$ComicsTableOrderingComposer,
          $$ComicsTableAnnotationComposer,
          $$ComicsTableCreateCompanionBuilder,
          $$ComicsTableUpdateCompanionBuilder,
          (Comic, BaseReferences<_$AppDatabase, $ComicsTable, Comic>),
          Comic,
          PrefetchHooks Function()
        > {
  $$ComicsTableTableManager(_$AppDatabase db, $ComicsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ComicsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ComicsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ComicsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<double> fileMtime = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> series = const Value.absent(),
                Value<String?> issue = const Value.absent(),
                Value<String?> volume = const Value.absent(),
                Value<String?> year = const Value.absent(),
                Value<String?> month = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                Value<int?> pageCount = const Value.absent(),
                Value<String?> writer = const Value.absent(),
                Value<String?> penciller = const Value.absent(),
                Value<String?> inker = const Value.absent(),
                Value<String?> colorist = const Value.absent(),
                Value<String?> letterer = const Value.absent(),
                Value<String?> editor = const Value.absent(),
                Value<String?> coverArtist = const Value.absent(),
                Value<int> currentPage = const Value.absent(),
                Value<double?> lastRead = const Value.absent(),
                Value<String?> sourceUrl = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<String?> manga = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> imprint = const Value.absent(),
                Value<String?> genre = const Value.absent(),
                Value<String?> web = const Value.absent(),
              }) => ComicsCompanion(
                id: id,
                filePath: filePath,
                fileMtime: fileMtime,
                title: title,
                series: series,
                issue: issue,
                volume: volume,
                year: year,
                month: month,
                publisher: publisher,
                summary: summary,
                pageCount: pageCount,
                writer: writer,
                penciller: penciller,
                inker: inker,
                colorist: colorist,
                letterer: letterer,
                editor: editor,
                coverArtist: coverArtist,
                currentPage: currentPage,
                lastRead: lastRead,
                sourceUrl: sourceUrl,
                status: status,
                manga: manga,
                notes: notes,
                imprint: imprint,
                genre: genre,
                web: web,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String filePath,
                required double fileMtime,
                Value<String?> title = const Value.absent(),
                Value<String?> series = const Value.absent(),
                Value<String?> issue = const Value.absent(),
                Value<String?> volume = const Value.absent(),
                Value<String?> year = const Value.absent(),
                Value<String?> month = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                Value<int?> pageCount = const Value.absent(),
                Value<String?> writer = const Value.absent(),
                Value<String?> penciller = const Value.absent(),
                Value<String?> inker = const Value.absent(),
                Value<String?> colorist = const Value.absent(),
                Value<String?> letterer = const Value.absent(),
                Value<String?> editor = const Value.absent(),
                Value<String?> coverArtist = const Value.absent(),
                Value<int> currentPage = const Value.absent(),
                Value<double?> lastRead = const Value.absent(),
                Value<String?> sourceUrl = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<String?> manga = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> imprint = const Value.absent(),
                Value<String?> genre = const Value.absent(),
                Value<String?> web = const Value.absent(),
              }) => ComicsCompanion.insert(
                id: id,
                filePath: filePath,
                fileMtime: fileMtime,
                title: title,
                series: series,
                issue: issue,
                volume: volume,
                year: year,
                month: month,
                publisher: publisher,
                summary: summary,
                pageCount: pageCount,
                writer: writer,
                penciller: penciller,
                inker: inker,
                colorist: colorist,
                letterer: letterer,
                editor: editor,
                coverArtist: coverArtist,
                currentPage: currentPage,
                lastRead: lastRead,
                sourceUrl: sourceUrl,
                status: status,
                manga: manga,
                notes: notes,
                imprint: imprint,
                genre: genre,
                web: web,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ComicsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ComicsTable,
      Comic,
      $$ComicsTableFilterComposer,
      $$ComicsTableOrderingComposer,
      $$ComicsTableAnnotationComposer,
      $$ComicsTableCreateCompanionBuilder,
      $$ComicsTableUpdateCompanionBuilder,
      (Comic, BaseReferences<_$AppDatabase, $ComicsTable, Comic>),
      Comic,
      PrefetchHooks Function()
    >;
typedef $$FeedsTableCreateCompanionBuilder =
    FeedsCompanion Function({
      required String id,
      required String name,
      required String url,
      Value<String> authType,
      Value<String?> username,
      Value<String?> password,
      Value<String?> bearerToken,
      Value<String?> apiKey,
      Value<String?> iconUrl,
      Value<bool> verifySsl,
      Value<String> pagingMode,
      Value<bool> skipDetailView,
      Value<String> searchHistory,
      Value<String> pinnedSearches,
      Value<String> customHeaders,
      Value<String> collapsedGroups,
      Value<String> labelFocus,
      Value<String?> feedKind,
      Value<String> layout,
      Value<int> rowid,
    });
typedef $$FeedsTableUpdateCompanionBuilder =
    FeedsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> url,
      Value<String> authType,
      Value<String?> username,
      Value<String?> password,
      Value<String?> bearerToken,
      Value<String?> apiKey,
      Value<String?> iconUrl,
      Value<bool> verifySsl,
      Value<String> pagingMode,
      Value<bool> skipDetailView,
      Value<String> searchHistory,
      Value<String> pinnedSearches,
      Value<String> customHeaders,
      Value<String> collapsedGroups,
      Value<String> labelFocus,
      Value<String?> feedKind,
      Value<String> layout,
      Value<int> rowid,
    });

class $$FeedsTableFilterComposer extends Composer<_$AppDatabase, $FeedsTable> {
  $$FeedsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authType => $composableBuilder(
    column: $table.authType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get password => $composableBuilder(
    column: $table.password,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bearerToken => $composableBuilder(
    column: $table.bearerToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apiKey => $composableBuilder(
    column: $table.apiKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconUrl => $composableBuilder(
    column: $table.iconUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get verifySsl => $composableBuilder(
    column: $table.verifySsl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pagingMode => $composableBuilder(
    column: $table.pagingMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get skipDetailView => $composableBuilder(
    column: $table.skipDetailView,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchHistory => $composableBuilder(
    column: $table.searchHistory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pinnedSearches => $composableBuilder(
    column: $table.pinnedSearches,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customHeaders => $composableBuilder(
    column: $table.customHeaders,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collapsedGroups => $composableBuilder(
    column: $table.collapsedGroups,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labelFocus => $composableBuilder(
    column: $table.labelFocus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedKind => $composableBuilder(
    column: $table.feedKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get layout => $composableBuilder(
    column: $table.layout,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FeedsTableOrderingComposer
    extends Composer<_$AppDatabase, $FeedsTable> {
  $$FeedsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authType => $composableBuilder(
    column: $table.authType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get password => $composableBuilder(
    column: $table.password,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bearerToken => $composableBuilder(
    column: $table.bearerToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apiKey => $composableBuilder(
    column: $table.apiKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconUrl => $composableBuilder(
    column: $table.iconUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get verifySsl => $composableBuilder(
    column: $table.verifySsl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pagingMode => $composableBuilder(
    column: $table.pagingMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get skipDetailView => $composableBuilder(
    column: $table.skipDetailView,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchHistory => $composableBuilder(
    column: $table.searchHistory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pinnedSearches => $composableBuilder(
    column: $table.pinnedSearches,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customHeaders => $composableBuilder(
    column: $table.customHeaders,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collapsedGroups => $composableBuilder(
    column: $table.collapsedGroups,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labelFocus => $composableBuilder(
    column: $table.labelFocus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedKind => $composableBuilder(
    column: $table.feedKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get layout => $composableBuilder(
    column: $table.layout,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FeedsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FeedsTable> {
  $$FeedsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get authType =>
      $composableBuilder(column: $table.authType, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get password =>
      $composableBuilder(column: $table.password, builder: (column) => column);

  GeneratedColumn<String> get bearerToken => $composableBuilder(
    column: $table.bearerToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get apiKey =>
      $composableBuilder(column: $table.apiKey, builder: (column) => column);

  GeneratedColumn<String> get iconUrl =>
      $composableBuilder(column: $table.iconUrl, builder: (column) => column);

  GeneratedColumn<bool> get verifySsl =>
      $composableBuilder(column: $table.verifySsl, builder: (column) => column);

  GeneratedColumn<String> get pagingMode => $composableBuilder(
    column: $table.pagingMode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get skipDetailView => $composableBuilder(
    column: $table.skipDetailView,
    builder: (column) => column,
  );

  GeneratedColumn<String> get searchHistory => $composableBuilder(
    column: $table.searchHistory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pinnedSearches => $composableBuilder(
    column: $table.pinnedSearches,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customHeaders => $composableBuilder(
    column: $table.customHeaders,
    builder: (column) => column,
  );

  GeneratedColumn<String> get collapsedGroups => $composableBuilder(
    column: $table.collapsedGroups,
    builder: (column) => column,
  );

  GeneratedColumn<String> get labelFocus => $composableBuilder(
    column: $table.labelFocus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feedKind =>
      $composableBuilder(column: $table.feedKind, builder: (column) => column);

  GeneratedColumn<String> get layout =>
      $composableBuilder(column: $table.layout, builder: (column) => column);
}

class $$FeedsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FeedsTable,
          Feed,
          $$FeedsTableFilterComposer,
          $$FeedsTableOrderingComposer,
          $$FeedsTableAnnotationComposer,
          $$FeedsTableCreateCompanionBuilder,
          $$FeedsTableUpdateCompanionBuilder,
          (Feed, BaseReferences<_$AppDatabase, $FeedsTable, Feed>),
          Feed,
          PrefetchHooks Function()
        > {
  $$FeedsTableTableManager(_$AppDatabase db, $FeedsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FeedsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FeedsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FeedsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String> authType = const Value.absent(),
                Value<String?> username = const Value.absent(),
                Value<String?> password = const Value.absent(),
                Value<String?> bearerToken = const Value.absent(),
                Value<String?> apiKey = const Value.absent(),
                Value<String?> iconUrl = const Value.absent(),
                Value<bool> verifySsl = const Value.absent(),
                Value<String> pagingMode = const Value.absent(),
                Value<bool> skipDetailView = const Value.absent(),
                Value<String> searchHistory = const Value.absent(),
                Value<String> pinnedSearches = const Value.absent(),
                Value<String> customHeaders = const Value.absent(),
                Value<String> collapsedGroups = const Value.absent(),
                Value<String> labelFocus = const Value.absent(),
                Value<String?> feedKind = const Value.absent(),
                Value<String> layout = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FeedsCompanion(
                id: id,
                name: name,
                url: url,
                authType: authType,
                username: username,
                password: password,
                bearerToken: bearerToken,
                apiKey: apiKey,
                iconUrl: iconUrl,
                verifySsl: verifySsl,
                pagingMode: pagingMode,
                skipDetailView: skipDetailView,
                searchHistory: searchHistory,
                pinnedSearches: pinnedSearches,
                customHeaders: customHeaders,
                collapsedGroups: collapsedGroups,
                labelFocus: labelFocus,
                feedKind: feedKind,
                layout: layout,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String url,
                Value<String> authType = const Value.absent(),
                Value<String?> username = const Value.absent(),
                Value<String?> password = const Value.absent(),
                Value<String?> bearerToken = const Value.absent(),
                Value<String?> apiKey = const Value.absent(),
                Value<String?> iconUrl = const Value.absent(),
                Value<bool> verifySsl = const Value.absent(),
                Value<String> pagingMode = const Value.absent(),
                Value<bool> skipDetailView = const Value.absent(),
                Value<String> searchHistory = const Value.absent(),
                Value<String> pinnedSearches = const Value.absent(),
                Value<String> customHeaders = const Value.absent(),
                Value<String> collapsedGroups = const Value.absent(),
                Value<String> labelFocus = const Value.absent(),
                Value<String?> feedKind = const Value.absent(),
                Value<String> layout = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FeedsCompanion.insert(
                id: id,
                name: name,
                url: url,
                authType: authType,
                username: username,
                password: password,
                bearerToken: bearerToken,
                apiKey: apiKey,
                iconUrl: iconUrl,
                verifySsl: verifySsl,
                pagingMode: pagingMode,
                skipDetailView: skipDetailView,
                searchHistory: searchHistory,
                pinnedSearches: pinnedSearches,
                customHeaders: customHeaders,
                collapsedGroups: collapsedGroups,
                labelFocus: labelFocus,
                feedKind: feedKind,
                layout: layout,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FeedsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FeedsTable,
      Feed,
      $$FeedsTableFilterComposer,
      $$FeedsTableOrderingComposer,
      $$FeedsTableAnnotationComposer,
      $$FeedsTableCreateCompanionBuilder,
      $$FeedsTableUpdateCompanionBuilder,
      (Feed, BaseReferences<_$AppDatabase, $FeedsTable, Feed>),
      Feed,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ComicsTableTableManager get comics =>
      $$ComicsTableTableManager(_db, _db.comics);
  $$FeedsTableTableManager get feeds =>
      $$FeedsTableTableManager(_db, _db.feeds);
}
