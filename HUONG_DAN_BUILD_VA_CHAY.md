# Hướng dẫn build và chạy Finra trên laptop

## 1. Chuẩn bị

- Cài Git và Docker Desktop, mở Docker Desktop và đợi Docker Engine sẵn sàng. Windows dùng Linux containers và bật WSL 2 theo trình cài Docker Desktop. Linux có thể dùng Docker Engine cùng plugin Docker Compose.
- Khuyến nghị laptop có RAM 8 GB trở lên, cấp cho Docker ít nhất 4 GB RAM và còn trống khoảng 10 GB ổ đĩa.
- Có kết nối Internet khi clone và build lần đầu. Không cần cài Node.js, .NET hoặc PostgreSQL trên máy.
- Tài khoản GitHub phải có quyền truy cập nếu repo là private. Đăng nhập bằng cơ chế Git credential của máy, không chèn token vào lệnh clone.

Kiểm tra trong terminal:

```text
git --version
docker version
docker compose version
```

## 2. Clone, build và chạy trên Windows

Mở PowerShell tại thư mục muốn lưu dự án:

```powershell
git clone https://github.com/nhankotu/PTTCDuyDat.git
cd PTTCDuyDat
powershell -NoProfile -ExecutionPolicy Bypass -File .\finance-dashboard\scripts\laptop.ps1 build
powershell -NoProfile -ExecutionPolicy Bypass -File .\finance-dashboard\scripts\laptop.ps1 start
```

`build` tạo Docker image frontend/backend từ source. `start` tạo database, khởi tạo schema và tài khoản, sau đó đợi giao diện cùng API sẵn sàng (tối đa 300 giây). Lần đầu có thể mất vài phút để tải dependency/image. Script tự tạo `finance-dashboard/.env.laptop` từ file mẫu khi chưa có; giữ nguyên file này cho các lần chạy sau.

## 3. Clone, build và chạy trên macOS / Linux

```sh
git clone https://github.com/nhankotu/PTTCDuyDat.git
cd PTTCDuyDat
sh finance-dashboard/scripts/laptop.sh build
sh finance-dashboard/scripts/laptop.sh start
```

Các Docker image được build theo kiến trúc máy đang chạy Docker. Trên Apple Silicon, ưu tiên tự build bằng lệnh trên.

## 4. Truy cập và sử dụng

| Nội dung | Địa chỉ / thông tin |
| --- | --- |
| Giao diện | http://localhost:3000 |
| Swagger API | http://localhost:8080/swagger |
| Kiểm tra API qua frontend | http://localhost:3000/api/health |
| Tài khoản quản trị khởi tạo | `admin` / `admin123` |

Đăng nhập quản trị, đổi mật khẩu trong phần quản lý người dùng, sau đó import các file Excel của khách hàng và tạo tài khoản/phân quyền khi cần. Database mới chưa có dữ liệu báo cáo của máy bàn giao; clone repo không sao chép dữ liệu đang chạy trên server hoặc laptop khác. Bộ SQL khởi tạo chỉ tạo sẵn tài khoản `admin`.

Bộ chạy laptop gồm PostgreSQL, backend .NET và frontend Nginx. Backend hiện dùng `LocalStorageService`, lưu file gốc trong volume `laptop_uploads`; bộ này không cần MinIO. Frontend gọi `/api` qua Nginx tới backend trên laptop, không lấy URL Render trong `frontend/.env`.

## 5. Các lệnh thường dùng

Chạy tại thư mục gốc repo. Trên Windows, thay `<action>` trong lệnh sau bằng hành động ở bảng:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\finance-dashboard\scripts\laptop.ps1 <action>
```

Trên macOS / Linux:

```sh
sh finance-dashboard/scripts/laptop.sh <action>
```

| Action | Công dụng |
| --- | --- |
| `build` | Build lại frontend/backend, cập nhật base image nếu có |
| `start` | Khởi chạy và đợi sẵn sàng; tự build nếu chưa có image |
| `stop` | Dừng và gỡ container, giữ các volume dữ liệu |
| `status` | Xem trạng thái và cổng dịch vụ |
| `logs` | Theo dõi log; nhấn Ctrl+C để thoát xem log |
| `export` | Build, tải image PostgreSQL và xuất cả 3 image thành file tar |
| `load` | Nạp cả 3 image từ file tar đã nhận |

Cập nhật source khi không có thay đổi riêng cần giữ:

```text
git pull --ff-only
```

Sau đó chạy `build`, rồi `start`. Không chạy `stop` trước khi build để tránh phải dừng ứng dụng trong lúc build. Các file SQL trong `db/init` chỉ tự chạy khi database được tạo lần đầu; cập nhật schema cho database cũ cần được kiểm tra theo phiên bản bàn giao. Sao lưu dữ liệu trước khi nâng cấp.

## 6. Chạy bằng gói image build sẵn

Người bàn giao chạy action `export`. File tạo ra tại:

```text
artifacts/finra-laptop-images.tar
```

File chứa image backend, frontend và PostgreSQL, không chứa dữ liệu nghiệp vụ hay file `.env.laptop`. Thư mục `artifacts` được bỏ qua bởi Git vì file có dung lượng lớn; gửi file này qua kênh chia sẻ file hoặc đính kèm GitHub Release. Khách vẫn cần clone đúng phiên bản repo để có compose, script và SQL khởi tạo tương ứng.

Gửi kèm `finra-laptop-images.tar.sha256` để đối chiếu file sau khi tải. Windows dùng `Get-FileHash .\artifacts\finra-laptop-images.tar -Algorithm SHA256` và so sánh với mã trong file `.sha256`. Linux chạy `sha256sum -c finra-laptop-images.tar.sha256` tại thư mục `artifacts`; macOS dùng `shasum -a 256 -c finra-laptop-images.tar.sha256`.

Sau khi clone, đặt file nhận được tại `artifacts/finra-laptop-images.tar` (tạo thư mục `artifacts` nếu chưa có), rồi chạy `load` và `start`, bỏ qua bước `build`. Với đủ 3 image và source đã clone, bước này có thể chạy không có Internet. Không chạy `build`/`export` khi cần giữ nguyên bản image đã nhận.

Có thể nạp từ vị trí khác trên Windows:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\finance-dashboard\scripts\laptop.ps1 load -ImageArchive "D:\BanGiao\finra-laptop-images.tar"
```

Trên macOS / Linux:

```sh
sh finance-dashboard/scripts/laptop.sh load /path/to/finra-laptop-images.tar
sh finance-dashboard/scripts/laptop.sh start
```

Gói được tạo trên máy bàn giao hiện tại dùng Linux AMD64 (Windows/Linux laptop Intel hoặc AMD chạy Linux containers). Máy ARM/Apple Silicon nên tự build; gói AMD64 cần Docker hỗ trợ giả lập và có thể chậm hơn. Chạy `export` trên máy ARM sẽ tạo gói ARM tương ứng.

## 7. Cấu hình và dữ liệu

Sửa `finance-dashboard/.env.laptop` nếu cần đổi `FRONTEND_PORT`, `BACKEND_PORT`, giới hạn upload hoặc thông tin bảo mật; chạy lại `start` sau khi sửa. Ví dụ nếu cổng 3000 bị chiếm, đặt `FRONTEND_PORT=3001` rồi mở http://localhost:3001. Hai cổng chỉ được bind vào `127.0.0.1`; bộ cấu hình này dành cho sử dụng tại laptop.

Mật khẩu database và JWT secret trong file mẫu dành cho chạy cục bộ. Có thể đổi trước lần khởi động đầu tiên; JWT secret cần ít nhất 32 ký tự. Đổi `POSTGRES_PASSWORD`, tên database hoặc user trong `.env.laptop` sau khi volume đã có dữ liệu không tự đổi thông tin bên trong PostgreSQL và có thể làm backend mất kết nối. Không commit `.env.laptop`.

Docker Compose dùng project `finra-laptop` và hai volume bền vững `finra-laptop_laptop_pgdata`, `finra-laptop_laptop_uploads`. Dừng container, khởi động lại laptop hoặc build lại image không xóa dữ liệu này. Cần mở Docker Desktop để chạy lại; có thể dùng `start` sau khi Docker đã sẵn sàng.

Không dùng `docker compose down -v`, xóa volume trong Docker Desktop hoặc Factory Reset Docker nếu muốn giữ dữ liệu. File tar image không phải bản sao lưu dữ liệu. Khi sao lưu/chuyển máy, cần lấy cả database và volume upload; nhờ bên bàn giao hỗ trợ nếu đã phát sinh dữ liệu quan trọng.

## 8. Xử lý lỗi

| Hiện tượng | Cách xử lý |
| --- | --- |
| Không kết nối được Docker daemon | Mở Docker Desktop, đợi Engine chạy; Windows kiểm tra chế độ Linux containers/WSL 2 |
| `port is already allocated` | Đổi cổng tương ứng trong `.env.laptop`, chạy lại `start` |
| Build không tải được package/image | Kiểm tra Internet, proxy/VPN và quyền truy cập registry; chạy lại `build` |
| `start` báo timeout hoặc unhealthy | Chạy `status` và `logs`, kiểm tra lỗi PostgreSQL/backend, dung lượng đĩa và RAM Docker; chạy lại `start` sau khi sửa |
| Frontend tải được nhưng đăng nhập lỗi | Kiểm tra http://localhost:3000/api/health (thay cổng nếu đã đổi), xem log backend; dùng tài khoản khởi tạo chỉ với database mới |
| Mật khẩu database không đúng sau khi sửa env | Khôi phục thông tin đã dùng khi khởi tạo hoặc thực hiện đổi mật khẩu bên trong PostgreSQL; không xóa volume để sửa lỗi nếu có dữ liệu cần giữ |
| `exec format error` khi dùng tar | Image không đúng kiến trúc CPU; tự build tại laptop khách |
| Không được chạy script PowerShell | Dùng nguyên lệnh `powershell -NoProfile -ExecutionPolicy Bypass -File ...` ở trên; nếu máy bị chính sách công ty chặn thì nhờ IT hỗ trợ |

Nếu cần gửi lỗi cho bên bàn giao, gửi kết quả `status` và phần log lỗi liên quan, tránh gửi mật khẩu, token hoặc dữ liệu khách hàng.
