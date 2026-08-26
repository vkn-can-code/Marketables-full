import Swal from 'sweetalert2';
import withReactContent from 'sweetalert2-react-content';

const MySwal = withReactContent(Swal);

// Base theme for Marketable
export const Toast = MySwal.mixin({
  toast: true,
  position: 'top-end',
  showConfirmButton: false,
  timer: 3000,
  timerProgressBar: true,
  background: '#ffffff',
  color: '#111827',
  didOpen: (toast) => {
    toast.onmouseenter = Swal.stopTimer;
    toast.onmouseleave = Swal.resumeTimer;
  }
});

export const ThemedAlert = MySwal.mixin({
  background: '#ffffff',
  color: '#111827',
  confirmButtonColor: '#0056D2',
  cancelButtonColor: '#f3f4f6',
  customClass: {
    confirmButton: 'bg-brand-primary text-white font-bold px-6 py-2.5 rounded-xl hover:bg-blue-700',
    cancelButton: 'bg-gray-100 text-gray-700 font-bold px-6 py-2.5 rounded-xl ml-3 hover:bg-gray-200',
    popup: 'border border-gray-100 rounded-2xl shadow-xl',
  },
  buttonsStyling: false,
});
