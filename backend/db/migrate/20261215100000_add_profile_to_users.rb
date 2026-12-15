# P3: a short bio and a small profile picture for every account.
# The picture is a small image (resized to 256 px in the browser) stored as text in the
# database, so no file storage service or image library is needed (Windows-friendly).
class AddProfileToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :bio,    :text
    add_column :users, :avatar, :text # "data:image/jpeg;base64,..." (max ~200 KB)

    add_check_constraint :users, "bio IS NULL OR char_length(bio) <= 500", name: "users_bio_length"
    add_check_constraint :users,
                         "avatar IS NULL OR (avatar LIKE 'data:image/%' AND char_length(avatar) <= 200000)",
                         name: "users_avatar_valid"
  end
end
