import UIKit

class ViewController: UIViewController {

    // MARK: - Data

    private var sections: [SettingsSection] = []
    private var itemsBySection: [UUID: [SettingsItem]] = [:]
    private var expandedSections: Set<UUID> = []
    private var searchText = ""

    // MARK: - Search

    private let searchController = UISearchController(searchResultsController: nil)

    // MARK: - Collection View

    private lazy var collectionView: UICollectionView = {

        let layout = UICollectionViewCompositionalLayout { _, _ in

            let itemSize = NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1.0),
                heightDimension: .absolute(50)
            )

            let item = NSCollectionLayoutItem(
                layoutSize: itemSize
            )

            let group = NSCollectionLayoutGroup.vertical(
                layoutSize: itemSize,
                subitems: [item]
            )

            let section = NSCollectionLayoutSection(
                group: group
            )

            section.interGroupSpacing = 8

            section.contentInsets = NSDirectionalEdgeInsets(
                top: 8,
                leading: 16,
                bottom: 16,
                trailing: 16
            )

            let headerSize = NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1.0),
                heightDimension: .absolute(50)
            )

            let header =
                NSCollectionLayoutBoundarySupplementaryItem(
                    layoutSize: headerSize,
                    elementKind:
                        UICollectionView.elementKindSectionHeader,
                    alignment: .top
                )

            section.boundarySupplementaryItems = [header]

            return section
        }

        return UICollectionView(
            frame: .zero,
            collectionViewLayout: layout
        )
    }()

    // MARK: - Diffable Data Source

    private var dataSource:
        UICollectionViewDiffableDataSource<
            SettingsSection,
            SettingsItem
        >!

    // MARK: - View Did Load

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Settings"
        view.backgroundColor = .systemBackground
        navigationController?.navigationBar.prefersLargeTitles = true

        searchController.searchBar.delegate = self
        searchController.obscuresBackgroundDuringPresentation = false
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "plus"),
            style: .plain,
            target: self,
            action: #selector(addButtonTapped)
        )

        setupCollectionView()

        createInitialData()
        configureDataSource()
        applySnapshot()
    }

    // MARK: - Collection View Setup

    private func setupCollectionView() {

        view.addSubview(collectionView)

        collectionView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        collectionView.register(
            SettingsCell.self,
            forCellWithReuseIdentifier:
                SettingsCell.reuseIdentifier
        )

        collectionView.register(
            SettingsHeaderView.self,
            forSupplementaryViewOfKind:
                UICollectionView.elementKindSectionHeader,
            withReuseIdentifier:
                SettingsHeaderView.reuseIdentifier
        )

        collectionView.delegate = self
    }



    // MARK: - Initial Data

    private func createInitialData() {

        let general = SettingsSection(
            title: "General"
        )

        let appearance = SettingsSection(
            title: "Appearance"
        )

        let account = SettingsSection(
            title: "Account"
        )

        sections = [
            general,
            appearance,
            account
        ]

        itemsBySection[general.id] = [
            SettingsItem(title: "Profile"),
            SettingsItem(title: "Notifications"),
            SettingsItem(title: "Privacy")
        ]

        itemsBySection[appearance.id] = [
            SettingsItem(title: "Dark Mode"),
            SettingsItem(title: "Text Size"),
            SettingsItem(title: "Wallpaper")
        ]

        itemsBySection[account.id] = [
            SettingsItem(title: "Account"),
            SettingsItem(title: "Subscription"),
            SettingsItem(title: "Sign Out")
        ]

        expandedSections = Set(
            sections.map { $0.id }
        )
    }

    // MARK: - Configure Diffable Data Source

    private func configureDataSource() {

        dataSource =
            UICollectionViewDiffableDataSource<
                SettingsSection,
                SettingsItem
            >(
                collectionView: collectionView
            ) {
                [weak self]
                collectionView,
                indexPath,
                itemIdentifier in

                guard self != nil else {
                    return nil
                }

                let cell =
                    collectionView.dequeueReusableCell(
                        withReuseIdentifier:
                            SettingsCell.reuseIdentifier,
                        for: indexPath
                    ) as! SettingsCell

                cell.titleLabel.text =
                    itemIdentifier.title

                cell.onDelete = { [weak self] in
                    self?.deleteItem(itemIdentifier)
                }

                return cell
            }

        dataSource.supplementaryViewProvider = {
            [weak self]
            collectionView,
            kind,
            indexPath in

            guard let self else {
                return SettingsHeaderView()
            }

            let header =
                collectionView.dequeueReusableSupplementaryView(
                    ofKind: kind,
                    withReuseIdentifier:
                        SettingsHeaderView.reuseIdentifier,
                    for: indexPath
                ) as! SettingsHeaderView

            guard let section =
                    self.dataSource.sectionIdentifier(
                        for: indexPath.section
                    )
            else {
                return header
            }

            let isExpanded =
                self.expandedSections.contains(
                    section.id
                )

            header.configure(
                title: section.title,
                isExpanded: isExpanded,
                onToggle: {
                    self.toggleSection(section)
                },
                onAdd: {
                    self.showAddItemAlert(to: section)
                },
                onDelete: {
                    self.deleteSection(section)
                }
            )

            return header
        }
    }

    // MARK: - Apply Snapshot

    private func applySnapshot(
        animatingDifferences: Bool = true
    ) {

        var snapshot =
            NSDiffableDataSourceSnapshot<
                SettingsSection,
                SettingsItem
            >()

        for section in sections {

            let allItems =
                itemsBySection[section.id] ?? []

            let visibleItems =
                allItems.filter { item in

                    let matchesSearch =
                        searchText.isEmpty ||
                        item.title.localizedCaseInsensitiveContains(
                            searchText
                        )

                    // When there is no search,
                    // respect expand/collapse.
                    let shouldShowBecauseExpanded =
                        searchText.isEmpty &&
                        expandedSections.contains(
                            section.id
                        )

                    // When searching,
                    // show matching items even
                    // if the section is collapsed.
                    let shouldShowBecauseOfSearch =
                        !searchText.isEmpty &&
                        matchesSearch

                    return shouldShowBecauseExpanded ||
                           shouldShowBecauseOfSearch
                }

            let shouldShowSection =
                searchText.isEmpty ||
                !visibleItems.isEmpty

            if shouldShowSection {

                snapshot.appendSections([
                    section
                ])

                snapshot.appendItems(
                    visibleItems,
                    toSection: section
                )
            }
        }

        dataSource.apply(
            snapshot,
            animatingDifferences:
                animatingDifferences
        )
    }

    // MARK: - Expand / Collapse

    private func toggleSection(
        _ section: SettingsSection
    ) {

        if expandedSections.contains(
            section.id
        ) {

            expandedSections.remove(
                section.id
            )

        } else {

            expandedSections.insert(
                section.id
            )
        }

        applySnapshot()
    }

    // MARK: - Delete Item

    private func deleteItem(
        _ item: SettingsItem
    ) {

        guard let section =
                sections.first(where: { section in

                    itemsBySection[section.id]?.contains(
                        where: { $0.id == item.id }
                    ) == true
                })
        else {
            return
        }

        itemsBySection[section.id]?.removeAll {
            $0.id == item.id
        }

        applySnapshot()
    }

    // MARK: - Delete Section

    private func deleteSection(
        _ section: SettingsSection
    ) {

        let alert = UIAlertController(
            title: "Delete Section",
            message:
                "Delete \(section.title)?",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        alert.addAction(
            UIAlertAction(
                title: "Delete",
                style: .destructive
            ) { [weak self] _ in

                guard let self else {
                    return
                }

                self.sections.removeAll {
                    $0.id == section.id
                }

                self.itemsBySection.removeValue(
                    forKey: section.id
                )

                self.expandedSections.remove(
                    section.id
                )

                self.applySnapshot()
            }
        )

        present(
            alert,
            animated: true
        )
    }

    // MARK: - Add Button

    @objc private func addButtonTapped() {
        showAddSectionAlert()
    }

    // MARK: - Add Item

    private func showAddItemAlert(
        to section: SettingsSection
    ) {

        let alert = UIAlertController(
            title: "New Item",
            message: "Enter item name",
            preferredStyle: .alert
        )

        alert.addTextField {
            $0.placeholder = "Item name"
        }

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        alert.addAction(
            UIAlertAction(
                title: "Add",
                style: .default
            ) { [weak self] _ in

                guard
                    let self,
                    let text =
                        alert.textFields?.first?.text,
                    !text.trimmingCharacters(
                        in: .whitespaces
                    ).isEmpty
                else {
                    return
                }

                let item =
                    SettingsItem(
                        title: text
                    )

                self.itemsBySection[
                    section.id,
                    default: []
                ].append(item)

                self.expandedSections.insert(
                    section.id
                )

                self.applySnapshot()
            }
        )

        present(
            alert,
            animated: true
        )
    }

    // MARK: - Add Section

    private func showAddSectionAlert() {

        let alert = UIAlertController(
            title: "New Section",
            message: "Enter section name",
            preferredStyle: .alert
        )

        alert.addTextField {
            $0.placeholder = "Section name"
        }

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        alert.addAction(
            UIAlertAction(
                title: "Add",
                style: .default
            ) { [weak self] _ in

                guard
                    let self,
                    let text =
                        alert.textFields?.first?.text,
                    !text.trimmingCharacters(
                        in: .whitespaces
                    ).isEmpty
                else {
                    return
                }

                let section =
                    SettingsSection(
                        title: text
                    )

                self.sections.append(
                    section
                )

                self.itemsBySection[
                    section.id
                ] = []

                self.expandedSections.insert(
                    section.id
                )

                self.applySnapshot()
            }
        )

        present(
            alert,
            animated: true
        )
    }
}

// MARK: - UICollectionViewDelegate

extension ViewController: UICollectionViewDelegate {

    func collectionView(
        _ collectionView: UICollectionView,
        didSelectItemAt indexPath: IndexPath
    ) {
        // Handle selection if needed
    }
}

// MARK: - UISearchBarDelegate

extension ViewController: UISearchBarDelegate {

    func searchBar(
        _ searchBar: UISearchBar,
        textDidChange searchText: String
    ) {

        self.searchText = searchText

        applySnapshot()
    }
}
