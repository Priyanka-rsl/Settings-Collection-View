import UIKit

class SettingsHeaderView: UICollectionReusableView {

    static let reuseIdentifier = "SettingsHeaderView"

    private let titleButton = UIButton(type: .system)
    private let addButton = UIButton(type: .system)
    private let deleteButton = UIButton(type: .system)

    var onToggle: (() -> Void)?
    var onAdd: (() -> Void)?
    var onDelete: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)

        backgroundColor = .systemBackground

        titleButton.contentHorizontalAlignment = .left
        titleButton.titleLabel?.font = .boldSystemFont(ofSize: 16)

        addButton.setTitle("+ Add", for: .normal)
        addButton.titleLabel?.font = .systemFont(ofSize: 16)
        
        deleteButton.setTitle("Delete", for: .normal)
        deleteButton.setTitleColor(.systemRed, for: .normal)
        deleteButton.titleLabel?.font = .systemFont(ofSize: 16)

        addSubview(titleButton)
        addSubview(addButton)
        addSubview(deleteButton)

        titleButton.translatesAutoresizingMaskIntoConstraints = false
        addButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            titleButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            titleButton.centerYAnchor.constraint(equalTo: centerYAnchor),

            addButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -16),
            addButton.firstBaselineAnchor.constraint(equalTo: titleButton.firstBaselineAnchor),

            deleteButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            deleteButton.firstBaselineAnchor.constraint(equalTo: titleButton.firstBaselineAnchor)
        ])

        titleButton.addTarget(self, action: #selector(toggleTapped), for: .touchUpInside)
        addButton.addTarget(self, action: #selector(addTapped), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
    }

    func configure(
        title: String,
        isExpanded: Bool,
        onToggle: @escaping () -> Void,
        onAdd: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) {

        let arrow = isExpanded ? "⌃" : "⌄"

        titleButton.setTitle(
            "\(arrow)  \(title)",
            for: .normal
        )

        self.onToggle = onToggle
        self.onAdd = onAdd
        self.onDelete = onDelete
    }

    @objc private func toggleTapped() {
        onToggle?()
    }

    @objc private func addTapped() {
        onAdd?()
    }

    @objc private func deleteTapped() {
        onDelete?()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onToggle = nil
        onAdd = nil
        onDelete = nil
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
